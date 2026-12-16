/// A two-piece set bonus that several five-star sets grant, so a 2pc + 2pc build can mix them.
public enum TwoPieceBonus: String, CaseIterable, Sendable {
  case atk, em, hp, def, er, physical, pyro, hydro, electro, cryo, anemo, geo, dendro

  /// Short form for chips: "ATK%", "ER".
  public var label: String {
    switch self {
    case .atk: "ATK%"
    case .em: "EM"
    case .hp: "HP%"
    case .def: "DEF%"
    case .er: "ER"
    case .physical: "Physical DMG"
    default: rawValue.capitalized + " DMG"
    }
  }

  /// Running-text form: "Energy Recharge", "Pyro DMG Bonus".
  public var name: String {
    switch self {
    case .em: "Elemental Mastery"
    case .er: "Energy Recharge"
    case .atk, .hp, .def: label
    default: label + " Bonus"
    }
  }

  /// "an ATK% set", "a Pyro DMG Bonus set".
  var aSet: String {
    let article = [.atk, .em, .hp, .er, .electro, .anemo].contains(self) ? "an" : "a"
    return "\(article) \(name) set"
  }

  /// The five-star sets whose two-piece bonus this is.
  public var sets: [String] {
    switch self {
    case .atk:
      [
        "Gladiator's Finale", "Shimenawa's Reminiscence", "Vermillion Hereafter",
        "Echoes of an Offering", "Nighttime Whispers in the Echoing Woods",
        "Fragment of Harmonic Whimsy", "Unfinished Reverie", "A Day Carved From Rising Winds",
        "Disenchantment in Deep Shadow", "Heart of the Furnace", "Scarlet Proof", "Epochal Advent",
      ]
    case .em:
      [
        "Wanderer's Troupe", "Gilded Dreams", "Flower of Paradise Lost",
        "Night of the Sky's Unveiling", "Aubade of Morningstar and Moon",
      ]
    case .hp: ["Tenacity of the Millelith", "Vourukasha's Glow"]
    case .def: ["Husk of Opulent Dreams"]
    case .er:
      [
        "Emblem of Severed Fate", "Silken Moon's Serenade", "Celestial Gift", "Empyrean Sojourn",
      ]
    case .physical: ["Pale Flame", "Bloodstained Chivalry"]
    case .pyro: ["Crimson Witch of Flames"]
    case .hydro: ["Heart of Depth", "Nymph's Dream"]
    case .electro: ["Thundering Fury"]
    case .cryo: ["Blizzard Strayer", "Finale of the Deep Galleries"]
    case .anemo: ["Viridescent Venerer", "Desert Pavilion Chronicle"]
    case .geo: ["Archaic Petra"]
    case .dendro: ["Deepwood Memories"]
    }
  }

  /// Normalized set names, as `Artifact.setKey` gives them.
  public var setKeys: Set<String> { Self.keys[self]! }
  private static let keys = Dictionary(
    uniqueKeysWithValues: allCases.map { ($0, Set($0.sets.map(Artifact.normalizeSet))) })
}

/// One set option of a build: a four-piece set, or two pieces each of two two-piece bonuses.
public enum SetChoice: Hashable, Sendable, ExpressibleByStringLiteral {
  case four(String)
  case two(TwoPieceBonus, TwoPieceBonus)

  public init(stringLiteral value: String) { self = .four(value) }

  /// "Golden Troupe", or "2pc ATK% + 2pc ER".
  public var name: String {
    switch self {
    case .four(let set): set
    case .two(let a, let b): "2pc \(a.label) + 2pc \(b.label)"
    }
  }

  public var requiredPieces: Int {
    switch self {
    case .four: 4
    case .two: 2
    }
  }

  /// Whether a piece counts toward this option. A four-star piece counts only toward a
  /// four-piece set it belongs to: two-piece options are built from five-star sets.
  public func matches(_ artifact: Artifact) -> Bool {
    switch self {
    case .four(let set): Artifact.normalizeSet(set) == artifact.setKey
    case .two(let a, let b):
      artifact.rarity == 5 && a.setKeys.union(b.setKeys).contains(artifact.setKey)
    }
  }

  /// The saved pieces a build wearing this option would wear instead of a piece that fits it.
  public var pool: ComparisonPool {
    switch self {
    case .four: .sameSet
    case .two(let a, let b): .twoPiece(a, b)
    }
  }

  /// What equipping it takes, for the set-activation condition.
  var requirement: String {
    switch self {
    case .four: "Requires 4 equipped pieces."
    case .two(let a, let b) where a == b:
      "Needs two pieces each of two different \(a.name) sets."
    case .two(let a, let b): "Needs two pieces each of \(a.aSet) and \(b.aSet)."
    }
  }
}
