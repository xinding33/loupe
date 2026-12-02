import Foundation

extension Stat {
  /// The short name players use, for chips: "ER", "CR", "ATK%".
  public var shortLabel: String {
    switch self {
    case .elementalMastery: "EM"
    case .energyRecharge: "ER"
    case .critRate: "CR"
    case .critDamage: "CD"
    default: label
    }
  }
}

/// How much a role or profile values one stat, from its roll weight.
public enum StatRelevance: Sendable, Equatable {
  /// A scored stat: full weight, or three quarters for a damage build's scaling stat.
  case core
  /// A tie-breaker at a quarter weight, such as ER for a damage dealer.
  case utility
  case unused

  public init(weight: Int) {
    self = weight >= 50 ? .core : weight > 0 ? .utility : .unused
  }

  public var label: String {
    switch self {
    case .core: "core"
    case .utility: "utility"
    case .unused: "unused"
    }
  }
}

/// One substat line as read from the card, with what the shown role makes of it.
public struct StatLine: Sendable, Equatable {
  public let stat: Stat
  public let value: Double
  /// Roll weight out of 100; see `RollWeights`.
  public let weight: Int
  /// The fewest rolls that make the value, so a misread shows as an odd count.
  public let rolls: Int?
  /// The fourth line, shown on the card but not counted until +4.
  public let pending: Bool

  public var relevance: StatRelevance { StatRelevance(weight: weight) }
  /// Weight in quarters, 0 to 4: 100 is 4, ATK% in a damage build (75) is 3, utility is 1.
  public var pips: Int { min(4, max(0, Int((Double(weight) / 25).rounded()))) }
}

/// The piece's lines in card order, scored by one role or profile, and which valued stats the
/// piece could carry at all. This is the "why" behind a grade: the letter comes from the expected
/// +20 score, and the score comes from these lines and their weights.
public struct StatBreakdown: Sendable, Equatable {
  public let main: Stat
  public let slot: Slot
  /// Substats in card order, then the unactivated line.
  public let lines: [StatLine]
  /// The main stat's own weight as a substat. A valued main can't also roll as a substat, which
  /// is why a piece with a valued main has fewer valued lines to find.
  public let mainWeight: Int
  /// Valued stats a piece of this main stat can carry as substats, by weight then card order.
  public let reachable: [Stat]
  /// Weights of the reachable stats.
  public let weights: [Stat: Int]

  public init(_ artifact: Artifact, profile: Profile) {
    main = artifact.main
    slot = artifact.slot
    let all = profile.weights
    func line(_ substat: Substat, pending: Bool) -> StatLine {
      StatLine(
        stat: substat.key, value: substat.value, weight: all[substat.key, default: 0],
        rolls: Artifact.possibleRollCounts(substat, rarity: artifact.rarity).min(),
        pending: pending)
    }
    lines =
      artifact.substats.map { line($0, pending: false) }
      + (artifact.unactivated.map { [line($0, pending: true)] } ?? [])
    mainWeight = all[artifact.main, default: 0]
    let order = Stat.substats
    let reachable = order.filter { $0 != artifact.main && all[$0, default: 0] > 0 }
      .sorted {
        let (left, right) = (all[$0, default: 0], all[$1, default: 0])
        return left != right
          ? left > right : order.firstIndex(of: $0)! < order.firstIndex(of: $1)!
      }
    self.reachable = reachable
    weights = all.filter { reachable.contains($0.key) }
  }

  /// Valued stats the piece has, in `reachable` order.
  public var present: [Stat] {
    let have = Set(lines.map(\.stat))
    return reachable.filter { have.contains($0) }
  }

  /// Valued stats the piece lacks, in `reachable` order. Once all four lines show, including the
  /// unactivated one, these can never appear.
  public var missing: [Stat] {
    let have = Set(lines.map(\.stat))
    return reachable.filter { !have.contains($0) }
  }

  /// Every line is known: four lines, counting the unactivated one.
  public var linesSettled: Bool { lines.count >= 4 }

  /// Plain-language reason for the grade, for a reader checking it against the card:
  /// "An ATK% goblet can roll 3 stats Alyosha values: Energy Recharge (core), CRIT Rate and ATK
  /// (utility). It has Energy Recharge and ATK."
  public func summary(for name: String) -> String {
    guard !reachable.isEmpty else {
      return "\(name) values no stat this \(main.label) \(slot.rawValue) can roll as a substat."
    }
    let core = reachable.filter { StatRelevance(weight: weights[$0, default: 0]) == .core }
    let utility = reachable.filter { StatRelevance(weight: weights[$0, default: 0]) == .utility }
    let groups = [
      core.isEmpty ? nil : Self.list(core.map(\.label)) + " (core)",
      utility.isEmpty ? nil : Self.list(utility.map(\.label)) + " (utility)",
    ].compactMap { $0 }
    let count = reachable.count
    let first =
      "\(Self.article(main.label)) \(main.label) \(slot.rawValue) can roll \(count) "
      + "\(count == 1 ? "stat" : "stats") \(name) values: \(groups.joined(separator: ", "))."
    let mainNote =
      mainWeight > 0 && slot != .flower && slot != .plume
      ? " \(main.label) is the main stat, so it can't also be a substat." : ""
    let has = present
    let second: String =
      if has.isEmpty {
        count == 1 ? " It doesn't have it." : " It has none of them."
      } else if has.count == count {
        count == 1 ? " It has it." : " It has all of them."
      } else {
        " It has \(Self.list(has.map(\.label)))"
          + (linesSettled ? ", and can't gain \(Self.list(missing.map(\.label)))." : ".")
      }
    return first + mainNote + second
  }

  static func list(_ items: [String]) -> String {
    switch items.count {
    case 0: ""
    case 1: items[0]
    case 2: "\(items[0]) and \(items[1])"
    default: items.dropLast().joined(separator: ", ") + " and " + items.last!
    }
  }

  static func article(_ word: String) -> String {
    // Stat labels read as letters ("an HP%", "an EM", "an ATK%") or words ("a CRIT Rate").
    let vowelSound = ["A", "E", "F", "H", "I", "L", "M", "N", "O", "R", "S", "X"]
    let initialism = word.prefix(3).allSatisfy { $0.isUppercase || !$0.isLetter }
    guard let first = word.first.map(String.init) else { return "a" }
    if initialism, vowelSound.contains(first) { return "An" }
    return ["A", "E", "I", "O", "U"].contains(first) ? "An" : "A"
  }
}

/// Where the piece's +20 outcomes land among the role's grade cutoffs, as fractions of one track.
public struct GradeTrack: Sendable, Equatable {
  public struct Zone: Sendable, Equatable {
    public let tier: ArtifactTier
    public let start: Double
    public let end: Double
  }

  public enum MarkerKind: String, Sendable, CaseIterable {
    case now, expected, p90, best, final

    public var label: String {
      switch self {
      case .now: "now"
      case .expected: "expected"
      case .p90: "P90"
      case .best: "best"
      case .final: "final"
      }
    }
  }

  /// One or more outcomes at the same place on the track.
  public struct Marker: Sendable, Equatable {
    /// The outcomes it stands for, lowest first; outcomes that tie or nearly tie share one.
    public let kinds: [MarkerKind]
    /// Score in `Potential` units, of the first kind.
    public let score: Double
    public let position: Double
    public let tier: ArtifactTier
    /// 0 above the track, 1 below; nil when the label fits on neither without overlapping
    /// another, and only the tick shows.
    public let row: Int?
    /// Where the label's middle goes, kept inside the track, as a fraction of its width.
    public let labelCenter: Double

    public var label: String { kinds.map(\.label).joined(separator: " · ") }
    /// The outcome the letter is read from.
    public var emphasized: Bool { kinds.contains(.expected) || kinds.contains(.final) }

    /// The label's width as a fraction of the track, at the overlay's 9-point type on its
    /// 336-point track.
    public static func labelWidth(_ label: String) -> Double { 0.0135 * Double(label.count) + 0.01 }
  }

  public let zones: [Zone]
  public let markers: [Marker]

  /// `cutoffs` are in `Profile.score` units, as `RollGrade.cutoffs` returns them; scores are in
  /// `Potential` units, a thousandth of those.
  public init?(cutoffs: RollGrade.Cutoffs, scores: [(MarkerKind, Double)]) {
    guard !cutoffs.isEmpty, !scores.isEmpty,
      scores.allSatisfy({ $0.1.isFinite }), cutoffs.allSatisfy({ $0.minimum.isFinite })
    else { return nil }
    let minimums = cutoffs.map { ($0.tier, max(0, $0.minimum / 1000)) }
    // The track runs a little past the S cutoff or the highest outcome, whichever is further.
    let top = max(minimums.map(\.1).max() ?? 0, scores.map(\.1).max() ?? 0) * 1.08
    guard top > 0 else { return nil }
    func position(_ score: Double) -> Double { min(1, max(0, score / top)) }
    // Cutoffs run S down to C; D fills the rest.
    var zones: [Zone] = []
    var end = 1.0
    for (tier, minimum) in minimums {
      let start = position(minimum)
      zones.append(Zone(tier: tier, start: min(start, end), end: end))
      end = min(start, end)
    }
    zones.append(Zone(tier: .d, start: 0, end: end))
    self.zones = zones.reversed()
    // Outcomes within a tick's width of each other share a marker.
    var groups: [(kinds: [MarkerKind], score: Double, position: Double)] = []
    for (kind, score) in scores.sorted(by: { $0.1 < $1.1 }) {
      let at = position(score)
      if let last = groups.last, at - last.position < 0.02 {
        groups[groups.count - 1].kinds.append(kind)
      } else {
        groups.append(([kind], score, at))
      }
    }
    // Each label takes the first row where it clears the last label there.
    var rightEdge: [Double] = [-1, -1]
    markers = groups.map { group in
      let label = group.kinds.map(\.label).joined(separator: " · ")
      let half = Marker.labelWidth(label) / 2
      let center = min(max(group.position, half), 1 - half)
      let row = (0..<2).first { center - half >= rightEdge[$0] + 0.01 }
      if let row { rightEdge[row] = center + half }
      return Marker(
        kinds: group.kinds, score: group.score, position: group.position,
        tier: RollGrade.tier(group.score * 1000, cutoffs: cutoffs), row: row,
        labelCenter: center)
    }
  }

  /// The track for an unfinished piece's forecast, or a finished piece's final score.
  public init?(cutoffs: RollGrade.Cutoffs, potential: Potential, finished: Bool) {
    let scores: [(MarkerKind, Double)] =
      finished
      ? [(.final, potential.currentScore)]
      : [
        (.now, potential.currentScore), (.expected, potential.expectedScore),
        (.p90, potential.summary.p90Score), (.best, potential.maximumScore),
      ]
    self.init(cutoffs: cutoffs, scores: scores)
  }
}
