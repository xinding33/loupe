import Foundation

public struct CharacterMatch: Sendable, Identifiable {
  public let role: CharacterRole
  public let setFit: CharacterSetFit
  public let conditions: [RoleCondition]
  public let reasons: [String]
  public let potential: Potential?
  public let potentialUnavailableReason: String?
  public let grades: CharacterGradeSummary?
  /// The role's set option the piece fits, if any: a four-piece set or a 2pc + 2pc option.
  public internal(set) var matchedSet: RoleSet? = nil
  /// A character can hold several roles, so the role identifies a match.
  public var id: String { roleID }
  public var characterID: String { role.characterID }
  public var characterName: String { role.characterName }
  public var roleID: String { role.roleID }
  public var roleName: String { role.roleName }
  public var usefulStats: [Stat] { role.usefulStats }
  public var secondaryStats: [Stat] { role.secondaryStats }
  public var profile: Profile { role.profile }
  /// The build's name when its character has several builds; see `CharacterRole.buildName`.
  public var buildName: String? { role.buildName }
  /// An on-set role wears this set's pieces, so only those compete with it; a 2pc + 2pc option
  /// wears any set granting either bonus. An off-piece fills the build's one off-set slot, which
  /// a piece of any set can fill.
  public var pool: ComparisonPool {
    matchedSet?.pool ?? (setFit == .offPiece ? .allSets : .sameSet)
  }

  /// How likely the build is to wear the piece, highest first. A 4+1 build's one off-set piece
  /// is usually the goblet, sometimes the sands or circlet, and rarely the flower or plume.
  public func wearRank(_ slot: Slot) -> Int {
    switch setFit {
    case .preferred: 3
    case .alternative: 2
    case .offPiece: slot == .goblet ? 2 : isRareOffPiece(slot) ? 0 : 1
    }
  }

  /// An off-set flower or plume: a 4+1 build rarely wears one, so verdicts count it only at a
  /// higher grade (`VerdictPolicy.offSetUnfinishedBar` and `offSetFinishedBar`).
  public func isRareOffPiece(_ slot: Slot) -> Bool {
    setFit == .offPiece && (slot == .flower || slot == .plume)
  }
}

public enum CharacterAssessment {
  public static let datasetVersion = CharacterRoles.datasetVersion
  public static let calibrationVersion = TierCalibration.version
  public static let coverageDescription = CharacterRoles.coverageDescription

  /// Potential users in stable identity order, not a cross-role strength ranking. Each role
  /// compares with the saved pieces it would wear instead; see `CharacterMatch.pool`.
  public static func evaluate(
    _ artifact: Artifact, inventory: [Artifact] = [], excluding: UUID? = nil,
    roles: [CharacterRole] = CharacterRoles.all, outcomes: RollOutcomes? = nil
  ) -> [CharacterMatch] {
    // One enumeration serves every role, and the caller's when it has one for this artifact; a
    // failure is reported per role below.
    let outcomes =
      outcomes.flatMap { $0.artifact == artifact ? $0 : nil } ?? (try? RollOutcomes(artifact))
    // Characters sharing an archetype and a pool share a forecast, so compute each once.
    struct ForecastKey: Hashable {
      let weights: [Stat: Int]
      let sets: Set<String>?
    }
    var forecasts: [ForecastKey: Result<Potential, Error>] = [:]
    // A four-star piece is only worth using for a character whose build lists its set.
    let fourStar = artifact.rarity == 4
    return roles.filter { role in
      role.mains[artifact.slot, default: []].contains(artifact.main)
        && (!fourStar || role.sets.contains { $0.matches(artifact) })
    }
    .sorted { $0.characterID < $1.characterID }
    .compactMap { role in
      guard !Task.isCancelled else { return nil }
      // The earliest option the piece fits decides, as the list is in order of preference.
      let set = role.sets.first { $0.matches(artifact) }
      let fit = set?.fit ?? .offPiece
      let pool = set?.pool ?? .allSets
      var conditions = role.conditions
      // An off-piece leaves four slots, enough for a four-piece set or a 2pc + 2pc mix.
      let bonuses =
        role.sets.contains { $0.requiredPieces == 2 }
        ? "the build's four-piece set or 2pc + 2pc mix" : "any required four-piece set"
      conditions.append(
        RoleCondition(
          .setActivation,
          set.map { "On-set candidate only. \($0.choice.requirement) \($0.condition)" }
            ?? "Off-piece candidate: the other four slots must supply \(bonuses). Loadout unknown."
        ))
      if artifact.main == .energyRecharge {
        conditions.append(
          RoleCondition(
            .mainStat,
            "ER main is eligible only when the full build needs it; that requirement is unknown.")
        )
      }
      if role.characterID == "kokomi" && artifact.slot == .goblet && artifact.main == .hpPercent {
        conditions.append(
          RoleCondition(
            .mainStat,
            "HP% goblet is a healing alternative; this screen does not compare it with Hydro damage."
          ))
      }
      let active = artifact.substats.filter { role.usefulStats.contains($0.key) }
      var reasons = [
        "\(artifact.main.label) is an eligible \(artifact.slot.label.lowercased()) main for this role."
      ]
      reasons.append(
        active.isEmpty
          ? "No active core substats. Main-stat compatibility alone is not a strong match."
          : "Active core stats: " + active.map { $0.key.label }.joined(separator: ", ") + ".")
      reasons.append(
        "Weighted useful-roll screening, not damage coefficients: " + role.profile.explanation
          + ".")
      if role.usefulStats == [.elementalMastery] && artifact.main == .elementalMastery {
        reasons.append(
          "EM main is useful for this role. An EM substat is impossible here; main-stat fit remains eligible without a core substat score."
        )
      }
      let potential: Potential?
      let unavailable: String?
      if fourStar {
        potential = nil
        unavailable = RollOutcomes.fourStarReason
      } else if !role.usefulStats.contains(where: { $0 != artifact.main }) {
        potential = nil
        unavailable =
          "\(artifact.main.label) main is useful, but this profile has no eligible core substats to compare. Secondary stats alone are not graded."
      } else {
        let key = ForecastKey(weights: role.profile.weights, sets: pool.setKeys(for: artifact))
        let forecast =
          forecasts[key]
          ?? Result {
            try Potential.evaluate(
              artifact, profile: role.profile, inventory: inventory, pool: pool,
              excluding: excluding, outcomes: outcomes)
          }
        forecasts[key] = forecast
        switch forecast {
        case .success(let value):
          potential = value
          unavailable = nil
        case .failure(let error):
          potential = nil
          unavailable = error.localizedDescription
        }
      }
      let grades = TierCalibration.evaluate(artifact, role: role, potential: potential)
      if grades == nil {
        reasons.append(
          "Ungraded: no final score or forecast, or no core substat can appear on this piece.")
      }
      return CharacterMatch(
        role: role, setFit: fit, conditions: conditions, reasons: reasons,
        potential: potential, potentialUnavailableReason: unavailable, grades: grades,
        matchedSet: set)
    }
  }
}
