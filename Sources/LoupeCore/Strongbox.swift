import Foundation

/// The Artifact Strongbox's Mystic Offering screen, where three five-star pieces of any set make
/// one Strongbox of a set you choose. Loupe ticks the +0 pieces it calls Fodder and locks the
/// ones worth keeping; you offer them yourself.
public enum Strongbox {
  /// Most pieces one offering takes. A click past it shows "Maximum amount reached".
  public static let capacity = 39

  /// What to do with a +0 piece once its card is read. The click that showed the card ticked it.
  public enum Choice: Equatable, Sendable {
    /// Fodder: leave it ticked.
    case offer
    /// Worth keeping: lock it, which unticks it too, so later runs pass over it and nothing
    /// feeds it by mistake.
    case lock
    /// Not judged: untick it and leave it unlocked.
    case untick
    /// Not a +0 piece after all, so the +0 pieces have ended: untick it and stop.
    case untickAndEnd
    /// Worth keeping and ticked before the click, maybe by this run: lock it, and take back a
    /// credit in case it had one. The app decides this, not `choice(for:verdict:)`.
    case lockTicked
  }

  /// Only a five-star +0 card read whole, with a verdict, is judged. Anything in doubt is
  /// unticked, never offered.
  public static func choice(for card: InventoryStitch.Card, verdict: VerdictKind?) -> Choice {
    guard case .read(let artifact) = card else { return .untick }
    guard artifact.level == 0 else { return .untickAndEnd }
    guard artifact.rarity == 5, let verdict else { return .untick }
    return verdict == .fodder ? .offer : .lock
  }

  /// How many pieces are ticked, from the two lines under the grid: "You can consume the
  /// currently selected materials to create N Artifact Strongbox(es)" and "(Amount required to
  /// obtain next Strongbox: k/3)", which make 3N + k. Nil unless both numbers read. Vision reads
  /// a lone 0 as O at times, and 1 as l or I.
  public static func ticked(in text: String) -> Int? {
    func number(_ pattern: String) -> Int? {
      guard let match = text.range(of: pattern, options: [.regularExpression, .caseInsensitive])
      else { return nil }
      let digits = String(text[match]).replacingOccurrences(
        of: pattern, with: "$1", options: [.regularExpression, .caseInsensitive])
      let fixed = String(
        digits.map { character -> Character in
          switch character {
          case "O", "o": "0"
          case "l", "I", "|": "1"
          default: character
          }
        })
      return Int(fixed)
    }
    guard let boxes = number(#"create\s+([0-9OolI|]{1,2})\s+Artifact"#),
      let toward = number(#"Strongbox\s*:\s*([0-9OolI|])\s*/\s*3"#), toward < 3
    else { return nil }
    return 3 * boxes + toward
  }
}

/// What a Strongbox run did, for its summary.
public struct StrongboxTally: Equatable, Sendable {
  /// Fodder pieces it ticked.
  public var offered = 0
  /// Pieces it locked, by their verdict.
  public var locked: [VerdictKind: Int] = [:]
  /// Pieces whose card couldn't be read, or wasn't judged, unticked and left unlocked.
  public var unread = 0
  /// Pieces ticked in all as the game counts them once the run has ended, nil when that
  /// couldn't be read.
  public var total: Int?
  /// The piece a click the run couldn't settle may have ticked, to say which piece a surplus
  /// may be.
  public var strayTick: String?

  public init() {}

  public var lockedCount: Int { locked.values.reduce(0, +) }

  /// Ticked pieces this run didn't tick as Fodder: ticked before it started, by hand, or by a
  /// click it couldn't settle. A piece already ticked is never credited, so a piece can't count
  /// twice. Nil when the count couldn't be read.
  public var unjudged: Int? { total.map { max(0, $0 - offered) } }

  /// What the run did, then `ending`, why it stopped.
  public func summary(ending: String) -> String {
    var parts: [String] = []
    if offered == 0 {
      parts.append("Ticked no pieces.")
    } else {
      parts.append("Ticked \(offered) Fodder piece\(offered == 1 ? "" : "s").")
    }
    if let total {
      let boxes = total / 3
      let rest = total % 3
      var holds = "The offering holds \(total): \(boxes) Strongbox\(boxes == 1 ? "" : "es")"
      if rest > 0 { holds += ", and \(rest) toward the next" }
      parts.append(holds + ".")
    }
    if lockedCount > 0 {
      let kinds: [(VerdictKind, String)] = [
        (.level, "to level"), (.keep, "to keep"), (.review, "to review"),
      ]
      let named = kinds.compactMap { kind, name in locked[kind].map { "\($0) \(name)" } }
      parts.append("Locked \(lockedCount): " + named.joined(separator: ", ") + ".")
    }
    if unread > 0 {
      parts.append(
        unread == 1
          ? "1 card couldn't be judged, so it's left unticked and unlocked."
          : "\(unread) cards couldn't be judged, so they're left unticked and unlocked.")
    }
    parts.append(ending)
    switch unjudged {
    case nil:
      parts.append("The count couldn't be read at the end: check the offering before offering.")
    case 0?: break
    case let extra?:
      parts.append(
        extra == 1
          ? "1 ticked piece wasn't ticked as Fodder by this run: check it before offering."
          : "\(extra) ticked pieces weren't ticked as Fodder by this run: check them before offering."
      )
      if let strayTick { parts.append(strayTick) }
    }
    return parts.joined(separator: " ")
  }
}
