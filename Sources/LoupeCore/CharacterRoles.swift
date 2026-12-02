import Foundation

public enum RoleConditionKind: String, Sendable {
  case energy, critBalance, team, rotation, setActivation, mainStat, coverage
}

public enum RoleConditionStatus: String, Sendable {
  case met, notMet, unknown
}

public struct RoleCondition: Sendable {
  public let kind: RoleConditionKind
  public let status: RoleConditionStatus
  public let explanation: String

  init(_ kind: RoleConditionKind, _ explanation: String) {
    self.kind = kind
    self.status = .unknown
    self.explanation = explanation
  }
}

public struct RoleSource: Sendable {
  public let url: String
  public let section: String
  public let sourceVersion: String
  public let reviewedOn: String
}

public enum CharacterSetFit: String, Sendable {
  case preferred, alternative, offPiece
}

public struct RoleSet: Sendable {
  public let choice: SetChoice
  public let fit: CharacterSetFit
  public let condition: String
  /// The set's name, or the two-piece bonuses: "2pc ATK% + 2pc ER".
  public var name: String { choice.name }
  public var requiredPieces: Int { choice.requiredPieces }
  /// Saved pieces that compete with a piece fitting this option.
  public var pool: ComparisonPool { choice.pool }

  init(_ choice: SetChoice, _ fit: CharacterSetFit, _ condition: String) {
    self.choice = choice
    self.fit = fit
    self.condition = condition
  }

  public func matches(_ artifact: Artifact) -> Bool { choice.matches(artifact) }
}

public struct CharacterRole: Sendable, Identifiable {
  public let characterID: String
  public let characterName: String
  public let roleID: String
  public let roleName: String
  public let mains: [Slot: [Stat]]
  public let usefulStats: [Stat]
  public let secondaryStats: [Stat]
  public let sets: [RoleSet]
  public let conditions: [RoleCondition]
  public let source: RoleSource
  /// False for roles generated from the archetype table rather than reviewed one by one.
  public internal(set) var isReviewed = true
  /// Weighted rolls; see `RollWeights`. Grading reads it for every role many times over, so it's
  /// worked out once.
  public let profile: Profile
  public var id: String { roleID }

  init(
    characterID: String, characterName: String, roleID: String, roleName: String,
    mains: [Slot: [Stat]], usefulStats: [Stat], secondaryStats: [Stat], sets: [RoleSet],
    conditions: [RoleCondition], source: RoleSource, isReviewed: Bool = true
  ) {
    self.characterID = characterID
    self.characterName = characterName
    self.roleID = roleID
    self.roleName = roleName
    self.mains = mains
    self.usefulStats = usefulStats
    self.secondaryStats = secondaryStats
    self.sets = sets
    self.conditions = conditions
    self.source = source
    self.isReviewed = isReviewed
    profile = Profile(
      roleID, weights: RollWeights.weights(useful: usefulStats, secondary: secondaryStats))
  }
  /// The archetype with exactly these scored stats. Every reviewed role has one.
  public var archetype: ArchetypeID? {
    Archetype.all.first { Set($0.usefulStats) == Set(usefulStats) }?.id
  }
  /// The role's name when its character has more than one build in the dataset, so a grade or
  /// verdict can say which build it is for. Nil for everyone else.
  public var buildName: String? {
    CharacterRoles.multiBuildCharacters.contains(characterID) ? roleName : nil
  }
}

public enum CharacterRoles {
  public static let reviewedVersion = "reviewed-2026-11-28.1"
  public static let datasetVersion = "\(reviewedVersion)+\(Roster.version)"
  public static let coverageDescription =
    "Every character in the archetype table, with each of its current builds, including unowned "
    + "ones and off-pieces. Builds can use four-piece sets or 2pc + 2pc mixes. "
    + "15 roles were reviewed one by one: Alhaitham, Bennett, Fischl, Furina, Itto, Kazuha, "
    + "Kokomi, Kuki Shinobu, Nahida, Neuvillette, Raiden Shogun, Sucrose, Xiangling, Xingqiu, "
    + "and Yelan. Other roles come from shared archetypes and are marked as such. "
    + "Experimental grades rank each piece against every possible new drop of its slot and main "
    + "stat, under the role's useful stats."
  public static let noMatchDescription =
    "No character role uses this slot and main stat. Manual profiles remain available."
  public static let excludedCoverage =
    "No full-build optimization, ownership filter, constellation or weapon variants, "
    + "Itto plunge/DEF-goblet builds, Kuki Quicken/pure healing, or Kokomi off-field/Bloom roles. "
    + "Also excludes Neuvillette reaction-specific builds, Yelan/Xingqiu on-field or Bloom builds, "
    + "Fischl non-Aggravate/physical, Nahida on-field/Nilou Bloom, Alhaitham non-Spread, "
    + "Raiden Overloaded, Kazuha carry/Thundering Fury, Sucrose Lunar-Charged, and Bennett "
    + "reaction-trigger variants; Raiden's Burst DPS and Bennett's invested build are archetype "
    + "builds, not reviewed. Four-star pieces outside a named four-piece set and unreviewed "
    + "equipment are outside coverage."

  public static let reviewed: [CharacterRole] = (pilot + expanded).sorted {
    $0.characterID < $1.characterID
  }

  /// Reviewed roles plus one role per character build. A reviewed role replaces the character's
  /// first build of the archetype it matches; the character's other builds are generated.
  public static let all: [CharacterRole] = {
    let generated = Roster.characters.flatMap { character in
      var covered = Set(
        reviewed.filter { $0.characterID == character.id }.compactMap(\.archetype))
      return character.builds.filter { covered.remove($0.archetype) == nil }.map {
        character.role($0)
      }
    }
    return (reviewed + generated).sorted {
      ($0.characterID, $0.isReviewed ? 0 : 1, $0.roleID)
        < ($1.characterID, $1.isReviewed ? 0 : 1, $1.roleID)
    }
  }()

  /// Characters with more than one role, whose grades and verdicts name the build.
  static let multiBuildCharacters: Set<String> = {
    var counts: [String: Int] = [:]
    for role in all { counts[role.characterID, default: 0] += 1 }
    return Set(counts.filter { $0.value > 1 }.keys)
  }()

  static let energy = RoleCondition(
    .energy,
    "ER requirement unknown: team, weapon, constellation, and rotation are not supplied. "
      + "ER counts only as a secondary stat unless the role scales on it. A card cannot "
      + "establish Burst readiness.")
  static let crit = RoleCondition(
    .critBalance,
    "Effective Crit Rate and Crit balance are unknown. This fixed profile counts Crit rolls "
      + "without a cap; it cannot determine overcap waste or predict damage gains.")

  static func mains(_ sands: [Stat], _ goblet: [Stat], _ circlet: [Stat]) -> [Slot: [Stat]] {
    [.flower: [.hp], .plume: [.atk], .sands: sands, .goblet: goblet, .circlet: circlet]
  }

  private static func source(_ url: String, _ section: String, _ version: String) -> RoleSource {
    RoleSource(url: url, section: section, sourceVersion: version, reviewedOn: "2026-09-26")
  }

  public static let pilot: [CharacterRole] = [
    CharacterRole(
      characterID: "furina", characterName: "Furina", roleID: "furina.off-field-hp",
      roleName: "Off-field HP damage / Burst support",
      mains: mains(
        [.hpPercent, .energyRecharge], [.hpPercent, .hydroDamage], [.critRate, .critDamage]),
      usefulStats: [.hpPercent, .critRate, .critDamage], secondaryStats: [.energyRecharge],
      sets: [
        RoleSet("Golden Troupe", .preferred, "Personal damage use assumes off-field Skill uptime."),
        RoleSet(
          "Tenacity of the Millelith", .alternative,
          "Team support use needs allies who benefit from ATK buffs."),
      ],
      conditions: [
        energy, crit,
        RoleCondition(
          .team, "Assumes a team healer and off-field damage mode; team context is unknown."),
      ],
      source: source(
        "https://www.prydwen.gg/genshin-impact/characters/furina",
        "Build: artifacts, stats, energy", "2026-09-25")),
    CharacterRole(
      characterID: "itto", characterName: "Arataki Itto", roleID: "itto.on-field-def",
      roleName: "On-field DEF damage",
      mains: mains([.defPercent], [.geoDamage], [.critRate, .critDamage]),
      usefulStats: [.defPercent, .critRate, .critDamage],
      secondaryStats: [.energyRecharge, .atkPercent],
      sets: [
        RoleSet(
          "Husk of Opulent Dreams", .preferred, "Husk's value depends on maintaining its stacks.")
      ],
      conditions: [
        energy, crit,
        RoleCondition(.rotation, "Assumes on-field Burst damage, not a plunge-specific build."),
      ],
      source: source(
        "https://keqingmains.com/q/itto-quickguide/", "Artifacts: ER, stats, sets",
        "5.6; set calculations 3.1")),
    CharacterRole(
      characterID: "xiangling", characterName: "Xiangling", roleID: "xiangling.reverse-vaporize",
      roleName: "Reverse Vaporize Burst damage",
      mains: mains(
        [.energyRecharge, .elementalMastery, .atkPercent], [.pyroDamage], [.critRate, .critDamage]),
      usefulStats: [.atkPercent, .elementalMastery, .critRate, .critDamage],
      secondaryStats: [.energyRecharge],
      sets: [
        RoleSet(
          "Emblem of Severed Fate", .preferred,
          "Assumes Burst damage; required ER depends on the rotation."),
        RoleSet("Crimson Witch of Flames", .alternative, "Requires Pyro reaction damage."),
        RoleSet(
          "Gilded Dreams", .alternative,
          "Requires reaction damage and the appropriate team composition."),
      ],
      conditions: [
        energy, crit,
        RoleCondition(
          .team,
          "Reverse Vaporize ownership is unknown. EM screening applies only when Xiangling triggers the reactions."
        ),
      ],
      source: source(
        "https://keqingmains.com/q/xiangling-quickguide/", "Artifacts: ER, stats, sets", "4.5")),
    CharacterRole(
      characterID: "kuki-shinobu", characterName: "Kuki Shinobu", roleID: "kuki-shinobu.hyperbloom",
      roleName: "Hyperbloom trigger",
      mains: mains([.elementalMastery], [.elementalMastery], [.elementalMastery]),
      usefulStats: [.elementalMastery], secondaryStats: [.energyRecharge, .hpPercent],
      sets: [
        RoleSet("Flower of Paradise Lost", .preferred, "Requires Shinobu to trigger Hyperbloom."),
        RoleSet(
          "Gilded Dreams", .alternative,
          "Requires reactions; the EM bonus depends on team elements."),
        RoleSet(
          .two(.em, .em), .alternative,
          "Close to the four-piece sets for Hyperbloom damage, and easier to farm."),
        RoleSet(
          "Instructor", .alternative,
          "Four-star. For Quicken teams; Shinobu must trigger a reaction on-field. Flower of "
            + "Paradise Lost is better for Hyperbloom."),
      ],
      conditions: [
        RoleCondition(
          .team,
          "Hyperbloom ownership and character level are unknown; assumes Shinobu triggers Dendro cores."
        ),
        RoleCondition(
          .energy,
          "ER supports optional Burst use; do not trade EM for a Burst target. HP% is healing utility."
        ),
      ],
      source: source(
        "https://keqingmains.com/q/shinobu-quickguide/", "Hyperbloom: ER, stats, sets", "5.4")),
    CharacterRole(
      characterID: "kokomi", characterName: "Sangonomiya Kokomi", roleID: "kokomi.on-field-healer",
      roleName: "On-field healer / enabler",
      mains: mains([.hpPercent, .energyRecharge], [.hydroDamage, .hpPercent], [.healing]),
      usefulStats: [.hpPercent], secondaryStats: [.energyRecharge, .hp],
      sets: [
        RoleSet(
          "Ocean-Hued Clam", .preferred,
          "Assumes on-field Burst healing; one piece does not establish Clam damage."),
        RoleSet(
          "Tenacity of the Millelith", .alternative,
          "Team support use needs allies who benefit from ATK buffs."),
      ],
      conditions: [
        energy,
        RoleCondition(
          .rotation,
          "Assumes on-field Burst use. Standard Kokomi has a Crit Rate penalty; neither Crit stat counts in this profile."
        ),
      ],
      source: source(
        "https://keqingmains.com/q/kokomi-quickguide/",
        "On-field healer/enabler; Flawless Strategy", "Luna V")),
  ]
}
