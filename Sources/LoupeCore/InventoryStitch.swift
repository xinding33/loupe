import Foundation

/// The in-game Inventory list, read card by card in list order and put together a screen at a
/// time.
///
/// Nothing measures how far a scroll went. After each scroll, the app reads the first row that
/// shows whole, and `place` finds it among the rows already read by its cards; the rows below it
/// on screen follow on from there. A scroll that went past everything read finds no place, and
/// the app scrolls back. So a row can't be skipped or read twice without notice, and two
/// identical cards in different tiles stay two pieces.
public struct InventoryStitch: Sendable {
  /// What a tile's card turned out to be.
  public enum Card: Equatable, Sendable {
    case read(Artifact)
    /// A card of a rarity Loupe doesn't save, by its text and level.
    case other(key: String, level: Int)
    /// No card could be read for the tile.
    case unread
    /// A tile past the part of the list the scan wants, which the app didn't take: in the
    /// Strongbox, a levelled or locked piece, or one more than the offering holds.
    case boundary

    /// What tells this card from another, whatever its roll rule. Nil when unread.
    public var key: String? {
      switch self {
      case .read(let artifact): artifact.cardKey
      case .other(let key, _): key
      case .unread, .boundary: nil
      }
    }

    public var level: Int? {
      switch self {
      case .read(let artifact): artifact.level
      case .other(_, let level): level
      case .unread, .boundary: nil
      }
    }
  }

  public enum Ending: Equatable, Sendable {
    /// Reached a piece below the minimum level.
    case belowMinimum
    /// Reached a tile past the part of the list wanted, as the app judged it.
    case boundary
    case endOfList
    /// The scan couldn't tell where it was.
    case lostTrack(String)
    /// The app stopped it.
    case stopped

    /// Whether every piece at or above the minimum level was read.
    public var isComplete: Bool { self == .belowMinimum || self == .boundary || self == .endOfList }
  }

  public let columns: Int
  public let minimumLevel: Int
  /// Every tile read, in list order: row by row, left to right.
  public private(set) var cards: [Card] = []
  public private(set) var ending: Ending?
  /// A vacant tile showed where the list ends.
  public private(set) var endSeen = false
  /// Which way the wheel turns the list down, as `CGEvent` counts lines; nil when the list
  /// doesn't scroll, or the scan didn't find out.
  public private(set) var down: Int?
  /// Wheel lines a row, as the scan last measured it.
  public private(set) var linesPerRow = guessedLinesPerRow

  public init(columns: Int, minimumLevel: Int = 1) {
    precondition(columns > 0)
    self.columns = columns
    self.minimumLevel = minimumLevel
  }

  /// Rows read so far, the last one possibly short at the end of the list.
  public var rows: Int { (cards.count + columns - 1) / columns }

  /// The pieces read, in list order.
  public var artifacts: [Artifact] {
    cards.compactMap { if case .read(let artifact) = $0 { artifact } else { nil } }
  }

  /// Cards of rarities Loupe doesn't save.
  public var others: Int { cards.filter { if case .other = $0 { true } else { false } }.count }

  /// Tiles whose card couldn't be read.
  public var missed: Int { cards.filter { $0 == .unread }.count }

  /// Which row already read `row` is, the cards of a row read at the top of a screen: the row
  /// whose cards agree with it wherever both were read, with at least two agreeing, or all of
  /// a row of one, and a row as long. Of several, the one nearest `expected`. Nil when none
  /// is, as after a scroll past every row read.
  public func place(_ row: [Card], near expected: Int?) -> Int? {
    guard !row.isEmpty else { return nil }
    let candidates = (0..<rows).filter { index in
      let start = index * columns
      let known = Array(cards[start..<min(cards.count, start + columns)])
      guard known.count == row.count else { return false }
      var agreeing = 0
      for (a, b) in zip(known, row) {
        guard let a = a.key, let b = b.key else { continue }
        guard a == b else { return false }
        agreeing += 1
      }
      return agreeing >= min(2, row.count)
    }
    guard candidates.count > 1 else { return candidates.first }
    guard let expected else { return nil }
    let nearest = candidates.min { abs($0 - expected) < abs($1 - expected) }!
    // Two rows equally near can't be told apart.
    let tied = candidates.filter { abs($0 - expected) == abs(nearest - expected) }
    return tied.count == 1 ? nearest : nil
  }

  /// Adds the next tile's card, in list order. `label` is the level read under the tile, if
  /// any. A card below the minimum ends the scan there, unless the label read a level at or
  /// above it: then one of the two is misread, and the tile is left unread. A boundary ends it
  /// without being added. Returns whether the scan goes on.
  @discardableResult public mutating func add(_ card: Card, label: Int? = nil) -> Bool {
    guard ending == nil else { return false }
    if card == .boundary {
      ending = .boundary
      return false
    }
    if let level = card.level, level < minimumLevel {
      guard let label, label >= minimumLevel else {
        ending = .belowMinimum
        return false
      }
      cards.append(.unread)
      return true
    }
    // The same for a +0 card under a levelled label when +0 pieces are read too: the same
    // lines can add up at either level, so neither can be trusted.
    if card.level == 0, let label, label > 0 {
      cards.append(.unread)
      return true
    }
    cards.append(card)
    return true
  }

  /// Ends the scan. `endSeen` when a vacant tile showed the end of the list.
  public mutating func finish(_ ending: Ending, endSeen: Bool = false) {
    guard self.ending == nil else { return }
    self.ending = ending
    self.endSeen = endSeen
  }

  /// The levels at which every piece was read, for telling which saved pieces are gone. Every
  /// level down to the minimum once the scan reached it, every level at a list seen to end,
  /// and otherwise only the levels above the lowest read, since the list is sorted by level. A
  /// tile that couldn't be read leaves out the levels it could have, those between the pieces
  /// either side of it, or any below the last when it's the last.
  public var coveredLevels: Set<Int> {
    guard let ending else { return [] }
    var covered: Set<Int>
    switch ending {
    case .endOfList where endSeen: covered = Set(0...20)
    case .belowMinimum: covered = Set(minimumLevel...20)
    default:
      guard let lowest = cards.compactMap(\.level).min(), lowest < 20 else { return [] }
      covered = Set((lowest + 1)...20)
    }
    for (index, card) in cards.enumerated() where card == .unread {
      let above = cards[..<index].last { $0.level != nil }?.level ?? 20
      let below = cards[(index + 1)...].first { $0.level != nil }?.level ?? 0
      covered.subtract(min(above, below)...max(above, below))
    }
    return covered
  }

  /// The levels a scan that ran to its end didn't cover: those below the minimum, those of
  /// unread tiles, and those at the end of a list seen to stop without a vacant tile. A saved
  /// record at one of them may still be in the game, or may be the earlier record of a piece
  /// read at a higher level, so `Inventory.mergeSweep` lists it beside such a piece.
  public var unsettledLevels: Set<Int> {
    guard ending?.isComplete == true else { return [] }
    return Set(0...20).subtracting(coveredLevels)
  }
}

/// What the scan does in the game, supplied by the app: look at the grid, click and read tiles,
/// turn the wheel, and wait.
@MainActor public protocol InventoryStitchGame: AnyObject {
  /// The grid as it shows now, once still. Nil when it can't be found.
  func screen() async throws -> InventoryStitch.Screen?
  /// Clicks each tile in turn and returns its card, in the same order: tiles not read yet, to
  /// add to the list.
  func read(_ tiles: [InventoryStitch.Tile]) async throws -> [InventoryStitch.Card]
  /// Clicks tiles to tell where the list is after a scroll. They may have been read already,
  /// so this mustn't change them.
  func look(_ tiles: [InventoryStitch.Tile]) async throws -> [InventoryStitch.Card]
  /// The app wants nothing more, as a full Strongbox offering: the scan ends before it scrolls
  /// or clicks again.
  var done: Bool { get }
  /// Lines a wheel turn takes to scroll a row, as seen in earlier scans, until a scroll is
  /// measured.
  var linesPerRowSeen: Double { get }
  /// Turns the wheel `lines` lines, positive as `CGEvent` counts up, and returns whether the
  /// grid moved.
  func scroll(_ lines: Int) async throws -> Bool
  /// How many rows the last scroll moved the list, either way, as the app measured it from
  /// pictures: infinity when the pictures couldn't tell, as after a long scroll, and nil when
  /// the app doesn't measure.
  var lastScrollRows: Double? { get }
  func pause(_ seconds: Double) async throws
  func log(_ line: String)
}

extension InventoryStitchGame {
  /// Where clicking a tile changes nothing, as in Inventory, looking is reading.
  public func look(_ tiles: [InventoryStitch.Tile]) async throws -> [InventoryStitch.Card] {
    try await read(tiles)
  }

  public var done: Bool { false }

  public var lastScrollRows: Double? { nil }
  public var linesPerRowSeen: Double { InventoryStitch.guessedLinesPerRow }
}

extension InventoryStitch {
  public struct Tile: Equatable, Sendable {
    /// Where to click, in window coordinates from the top left.
    public var point: CGPoint
    /// The level read under the tile, if any.
    public var label: Int?
    /// No tile here: the list has ended.
    public var vacant: Bool

    public init(point: CGPoint, label: Int? = nil, vacant: Bool = false) {
      self.point = point
      self.label = label
      self.vacant = vacant
    }
  }

  /// The rows the grid shows whole, top to bottom, each with a tile per column.
  public struct Screen: Equatable, Sendable {
    public var rows: [[Tile]]
    /// How far the first row sits below the highest it could and still show whole, in rows:
    /// 0 when it's just whole. Nil when not known; scrolls are then judged in whole rows.
    public var depth: Double?

    public init(rows: [[Tile]], depth: Double? = nil) {
      self.rows = rows
      self.depth = depth
    }
  }

  /// Reads the list from the top, which it must start at, down to the first piece below
  /// `minimumLevel` or the end. The error is why it stopped early, if it did.
  @MainActor public static func scan(
    _ game: some InventoryStitchGame, minimumLevel: Int = 1
  ) async -> (InventoryStitch, Error?) {
    var stitch: InventoryStitch?
    do {
      try await scan(game, minimumLevel: minimumLevel, into: &stitch)
      return (stitch ?? InventoryStitch(columns: 1, minimumLevel: minimumLevel), nil)
    } catch {
      var stopped = stitch ?? InventoryStitch(columns: 1, minimumLevel: minimumLevel)
      stopped.finish(.stopped)
      return (stopped, error)
    }
  }

  /// Reads on from part way down the list, where it shows now, rather than from the top: from
  /// the tile at `column` of `screen`'s row `row`, the tiles before it in that row taken as
  /// unread without a click. `down` and `linesPerRow` are what an earlier scan of the same list
  /// found, as `seekPlusZero` hands on.
  @MainActor public static func scan(
    _ game: some InventoryStitchGame, minimumLevel: Int = 1, resumingAt screen: Screen,
    row: Int, column: Int, down: Int?, linesPerRow: Double
  ) async -> (InventoryStitch, Error?) {
    let columns = screen.rows.first?.count ?? 1
    var stitch: InventoryStitch? = InventoryStitch(
      columns: max(1, columns), minimumLevel: minimumLevel)
    stitch!.down = down
    stitch!.linesPerRow = linesPerRow
    do {
      guard screen.rows.indices.contains(row), screen.rows[row].indices.contains(column) else {
        stitch!.finish(.lostTrack("Couldn't find the tile to start from."))
        return (stitch!, nil)
      }
      // The tiles before it in its row, by their place among the row's tiles that aren't vacant.
      let skip = screen.rows[row][..<column].filter { !$0.vacant }.count
      try await walk(
        game, from: screen, firstRow: row, skipping: skip, resumed: true, down: down,
        into: &stitch)
      return (stitch!, nil)
    } catch {
      stitch!.finish(.stopped)
      return (stitch!, error)
    }
  }

  /// Where `seekPlusZero` got to.
  public enum Seek: Equatable, Sendable {
    /// The tile at `column` of the screen's row `row` is the first +0 one after levelled ones.
    case found(Screen, row: Int, column: Int)
    /// The list ended with no +0 piece after the levelled ones.
    case endOfList
    case lostTrack(String)
  }

  /// From a screen partway down the list, scrolls down to the first +0 piece after a levelled
  /// one, by the labels under the tiles alone: it clicks nothing. In the Strongbox, sorted by
  /// Base EXP, the unlocked pieces come first, +0 before levelled, then the locked ones the same
  /// way, so that's where the locked pieces start.
  ///
  /// It scrolls two rows at a time, at most two fewer than a screen shows, enough that every
  /// pair of tiles side by side in the list shows together on some screen, and checks each
  /// scroll by the labels: the new
  /// screen's top row must read as one of the rows below the old screen's top, and the scroll,
  /// if the app could measure it, mustn't have gone much further than asked. One that fails
  /// either may have gone too far, so it's taken back and tried at half the distance, down to a
  /// row.
  /// A screen that starts with a +0 piece, once one has started with a levelled one, went past
  /// where they start, or just to it, and it backs up a row at a time until a screen shows them start.
  /// Once a screen shows them start below its second row, it scrolls that row up to the second,
  /// a few tries at most, so the walk that reads them on has the rows below to find its place
  /// by, much as from the top of the list.
  @MainActor public static func seekPlusZero(
    _ game: some InventoryStitchGame, down: Int?, linesPerRow: Double
  ) async throws -> Seek {
    let lost = Seek.lostTrack("Couldn't find where the +0 pieces start again.")
    let gone = Seek.lostTrack("The grid is no longer on screen.")
    guard var screen = try await game.screen(), !screen.rows.isEmpty else { return gone }
    let row = max(1, Int(linesPerRow.rounded()))
    var levelledSeen = false
    var backed = 0
    var aligned = 0
    for _ in 0..<2000 {
      if let (found, column) = plusZeroAfterLevelled(in: screen) {
        guard found > 1, let down, aligned < 3 else {
          return .found(screen, row: found, column: column)
        }
        aligned += 1
        game.log("seek: the +0 pieces start in row \(found); scrolling it up")
        // To the second row: to the top, a scroll a little further than measured would cut the
        // row off under the bar above the grid.
        let lines = max(1, Int((Double(found - 1) * linesPerRow).rounded()))
        guard try await game.scroll(down * lines) else {
          return .found(screen, row: found, column: column)
        }
        guard let next = try await game.screen(), !next.rows.isEmpty else { return gone }
        // Gone past them, up off the screen: back to where they showed.
        if plusZeroAfterLevelled(in: next) == nil {
          game.log("seek: that went too far; taking it back")
          guard try await game.scroll(-down * lines),
            let back = try await game.screen(), !back.rows.isEmpty
          else { return gone }
          screen = back
          aligned = 3
          continue
        }
        screen = next
        continue
      }
      guard let down else { return .endOfList }
      let labels = screen.rows.joined().filter { !$0.vacant }.compactMap(\.label)
      if levelledSeen, labels.first == 0 {
        // Past where they start, or just: the screen begins with +0 pieces.
        backed += 1
        guard backed <= 2 * screen.rows.count + 2 else { return lost }
        game.log("seek: the screen starts with +0 pieces; backing up a row")
        guard try await game.scroll(-down * row),
          let next = try await game.screen(), !next.rows.isEmpty
        else { return lost }
        screen = next
        continue
      }
      // Past the +0 pieces it started among, once a screen starts with a levelled one.
      if let first = labels.first, first > 0 { levelledSeen = true }
      // Two rows at most, where the app's measure of a scroll can be trusted.
      var rows = min(2, max(1, screen.rows.count - 2))
      while true {
        let lines = max(1, Int((Double(rows) * linesPerRow).rounded()))
        var moved = try await game.scroll(down * lines)
        if !moved {
          // The list may still be loading.
          game.log("seek: didn't move; waiting 2s")
          try await game.pause(2)
          moved = try await game.scroll(down * lines)
        }
        guard moved else { return .endOfList }
        guard let next = try await game.screen(), !next.rows.isEmpty else { return gone }
        // Measured further than asked, by more than a scroll can be off, or a top row that
        // wasn't below the old one: it may have passed what it's looking for.
        let measured = game.lastScrollRows
        let tooFar = measured.map { $0 > Double(rows) + 0.75 } ?? false
        if rows == 1 || (!tooFar && follows(next, screen)) {
          screen = next
          break
        }
        game.log(
          "seek: a scroll of \(rows) rows may have gone too far"
            + (measured.map { String(format: " (measured %.1f)", $0) } ?? "")
            + "; taking it back")
        guard try await game.scroll(-down * lines) else { return lost }
        // Back where it was, as far as the app can measure: a take-back that stopped short would
        // leave rows between unseen.
        if let measured, measured.isFinite, let back = game.lastScrollRows, back.isFinite {
          var short = measured - back
          for _ in 0..<3 where short > 0.5 {
            let more = max(1, Int((short * linesPerRow).rounded()))
            guard try await game.scroll(-down * more), let moved = game.lastScrollRows else {
              break
            }
            short -= moved
          }
          guard short <= 0.5 else { return lost }
        }
        rows = max(1, rows / 2)
      }
    }
    return lost
  }

  /// Whether `next`, a screen after a scroll down, can follow on from `screen`: its top row's
  /// labels read as those of one of `screen`'s rows below its top. Nothing else tells how far a
  /// scroll went without a click; rows alike in their labels pass for each other, so this only
  /// catches a scroll that went well past what `screen` showed.
  static func follows(_ next: Screen, _ screen: Screen) -> Bool {
    func labels(_ row: [Tile]) -> [Int?] { row.map { $0.vacant ? -1 : $0.label } }
    guard let top = next.rows.first else { return false }
    return screen.rows.dropFirst().contains { labels($0) == labels(top) }
  }

  /// The first tile labelled +0 after one labelled higher on the screen, in list order.
  static func plusZeroAfterLevelled(in screen: Screen) -> (row: Int, column: Int)? {
    var levelled = false
    for (row, tiles) in screen.rows.enumerated() {
      for (column, tile) in tiles.enumerated() where !tile.vacant {
        guard let label = tile.label else { continue }
        if label > 0 {
          levelled = true
        } else if levelled {
          return (row, column)
        }
      }
    }
    return nil
  }

  /// Lines a wheel turn of these takes to scroll a row, until a scroll shows how many.
  public static let guessedLinesPerRow = 10.0
  /// How far below the highest whole place a scroll aims the first of the rows it leaves on
  /// screen, in rows: room for a wheel line's worth of rounding, little enough that the screen
  /// still shows as many rows whole as it can.
  static let clearance = 0.15

  @MainActor private static func scan(
    _ game: some InventoryStitchGame, minimumLevel: Int, into result: inout InventoryStitch?
  ) async throws {
    guard let first = try await game.screen(), let width = first.rows.first?.count, width > 0
    else {
      var empty = InventoryStitch(columns: 1, minimumLevel: minimumLevel)
      empty.finish(.lostTrack("Couldn't find the Inventory grid."))
      result = empty
      return
    }
    result = InventoryStitch(columns: width, minimumLevel: minimumLevel)
    result!.linesPerRow = game.linesPerRowSeen

    // Which way is down, from the top: one way the list can't go, the other it can. Three
    // lines, so a still screen can't be mistaken for a move or the other way round.
    // Neither way moving may be the game slow to answer: look again after a wait.
    let probe = 3
    var down: Int?
    for wait in [0.0, 2.0, 4.0] where down == nil {
      if wait > 0 {
        game.log("the list didn't move either way; waiting \(Int(wait))s")
        try await game.pause(wait)
      }
      if try await game.scroll(probe) {
        _ = try await game.scroll(-probe)
        if try await game.scroll(-probe) {
          _ = try await game.scroll(probe)
          result!.finish(
            .lostTrack("The list wasn't at the top. Scroll it to the top, then scan."))
          return
        }
        down = probe.signum()
      } else if try await game.scroll(-probe) {
        _ = try await game.scroll(probe)
        down = -probe.signum()
      }
    }
    game.log("down is \(down.map(String.init) ?? "nowhere: the list doesn't scroll")")
    // Back to the top for sure: a turn back needn't undo a turn exactly, and at the top more
    // turns up do nothing.
    if let down { _ = try await game.scroll(-down * probe * 2) }
    result!.down = down

    // The first screen, read whole.
    guard let screen = try await game.screen(), !screen.rows.isEmpty else {
      result!.finish(.lostTrack("Couldn't find the Inventory grid."))
      return
    }
    try await walk(
      game, from: screen, firstRow: 0, skipping: 0, resumed: false, down: down, into: &result)
  }

  /// Reads the rows of `first`, the screen showing now, from row `firstRow` on, but for the
  /// first `skip` tiles of that row, taken as unread without a click; then scrolls on down and
  /// reads the rest. `resumed` when the screen isn't the top of the list.
  @MainActor private static func walk(
    _ game: some InventoryStitchGame, from first: Screen, firstRow: Int, skipping skip: Int,
    resumed: Bool, down: Int?, into result: inout InventoryStitch?
  ) async throws {
    var screen = first
    // A row that looks like the list's end, read but not added until a scroll down that
    // doesn't move the list bears it out.
    var pending: (row: [Tile], cards: [Card])?
    for (index, row) in screen.rows.enumerated() where index >= firstRow {
      let outcome = try await read(
        row, skipping: index == firstRow ? skip : 0,
        fullRowBelow: hasFullRow(screen.rows[(index + 1)...]), of: game, into: &result)
      if outcome == .ended { return }
      if outcome == .added { continue }
      if case .lastRow(let cards) = outcome {
        // A list that doesn't scroll shows all of itself.
        guard down != nil else {
          end(row, cards, into: &result)
          return
        }
        pending = (row, cards)
      }
      // What's left is for the next screen; the scroll goes by the rows that were rows.
      screen.rows = Array(screen.rows[..<index])
      break
    }
    guard let down else {
      result!.finish(.endOfList, endSeen: false)
      return
    }

    // The row read first is `firstRow` rows down the screen, so the screen's top row comes
    // before the first row read. The first scroll goes at least as far as the first row read
    // whole, so the row it shows first can be found among those read without clicking the
    // tiles left unread. Until the walk has found its place once, rows above the first read
    // weren't read, so a scroll's worth back could pass above them all, and a short scroll lands
    // above them: it looks a row at a time either side of where it landed instead.
    var top = -firstRow
    var placedOnce = !resumed
    var least =
      skip > 0
        || (screen.rows.indices.contains(firstRow)
          && screen.rows[firstRow].filter({ !$0.vacant }).count < 2)
      ? firstRow + 1 : firstRow
    var linesPerRow = result!.linesPerRow
    // Lines a row as last measured, and as last borne out by a measure like it, which turns
    // are sized by.
    var lastMeasure: Double?
    var trusted: Double?
    var idle = 0
    while result!.ending == nil {
      if game.done {
        result!.finish(.boundary)
        return
      }
      // Scroll so the screen's last two rows read come to the top, to find the place by: just
      // below it where the screen tells its depth, so the screen shows as many rows whole as
      // it can, and by whole rows where it doesn't. Two rows, so a turn a row too long still
      // leaves one read on screen; one row may share a few pieces with the next. A row at
      // least: a turn of a line or two may move the list too little to tell, and a list that
      // seems not to move is taken to have ended. And at least as far as the first row read.
      var rows: Double
      // Not before a resumed walk has found its place once: the screen it started from may not
      // show the rows read whole to aim by.
      if let depth = screen.depth, placedOnce {
        rows = max(1, Double(result!.rows - 2) - clearance - (Double(top) - depth))
      } else {
        rows = Double(max(1, screen.rows.count - 2))
      }
      rows = max(rows, Double(least))
      least = 0
      let lines = max(1, Int((rows * linesPerRow).rounded()))
      // Only turns that moved the list count toward where it should be.
      var moved = try await game.scroll(down * lines)
      var turned = moved ? lines : 0
      // A list that doesn't move may still be loading: wait, longer each time. Not as long
      // under a row that looks like the end: a list that stays put bears that out.
      for wait in pending == nil ? [2.0, 4.0, 6.0] : [2.0] where !moved {
        game.log("didn't move; waiting \(Int(wait))s")
        try await game.pause(wait)
        moved = try await game.scroll(down * lines)
        if moved { turned += lines }
      }
      guard moved else {
        if let pending {
          end(pending.row, pending.cards, into: &result)
        } else {
          result!.finish(.endOfList)
        }
        return
      }
      if pending != nil {
        game.log("the list moved on below what looked like its end; reading on")
        pending = nil
      }

      // Find the first row shown among the rows read; past them all, scroll back a scroll's
      // worth and look again. Any row read will do, so backing up too far does no harm.
      let row = max(1, Int(linesPerRow.rounded()))
      let tries = placedOnce ? 6 : 9
      // Rows from where it landed, before it has found its place: 1, -1, 2, -2…
      func offset(_ attempt: Int) -> Int {
        attempt % 2 == 0 ? attempt / 2 + 1 : -(attempt / 2 + 1)
      }
      var placed: Int?
      var next = screen
      var tookBack = false
      // Rows moved from where it landed, by the turns that moved the list.
      var shifted = 0
      for attempt in 0..<tries {
        guard let shown = try await game.screen(), let firstRow = shown.rows.first else {
          result!.finish(.lostTrack("The Inventory grid is no longer on screen."))
          return
        }
        next = shown
        var rowsMoved = Double(turned) / linesPerRow
        // Whether the first row shows at another depth than the turn's lines should put it at:
        // then the turn went other than measured, maybe a row or more, and where it went can't
        // be told from the depth.
        // A depth of a row or more is a first row left out, its strip not found.
        var offAim = false
        if let before = screen.depth, let after = shown.depth {
          let landing = Double(top) - before + rowsMoved
          let gap = landing.rounded(.up) - landing - after
          offAim = abs(gap - gap.rounded()) > 0.12 || after >= 1
          rowsMoved += after - before
        }
        let expected = top + Int(rowsMoved.rounded())
        // Where the first row shown may be the last read, or one not read yet, a row read can
        // pass for it only on every tile: rows read nearby may share a few pieces with it.
        placed = try await locate(
          firstRow, near: expected, in: result!,
          strictly: offAim || expected >= result!.rows - 1, game: game,
          highest: resumed ? result!.minimumLevel : nil)
        game.log(
          "first row shown is row \(placed.map(String.init) ?? "unknown"), expected \(expected)")
        if placed != nil { break }
        guard attempt < tries - 1 else { break }
        if placedOnce {
          _ = try await game.scroll(-down * lines)
          turned -= lines
          tookBack = true
        } else {
          let rows = offset(attempt) - shifted
          if try await game.scroll(down * rows * row) {
            turned += rows * row
            shifted = offset(attempt)
          }
        }
      }
      guard let placed else {
        result!.finish(.lostTrack("Couldn't find its place in the list after scrolling."))
        return
      }
      placedOnce = true
      // How far the list moved, to a fraction of a row where both screens tell their depth.
      var rowsMoved = Double(placed - top)
      let depths = screen.depth.flatMap { before in next.depth.map { (before, $0) } }
      if let (before, after) = depths { rowsMoved += before - after }
      if tookBack { lastMeasure = nil }
      // Not when it had to look a row at a time either side of where it landed: those turns
      // went both ways.
      if placed > top, turned > 0, rowsMoved > 0.5, shifted == 0 {
        // Within reason of the last measure: a scroll the game took late can't throw it off.
        let measure = Double(turned) / rowsMoved
        let bounded = min(2 * linesPerRow, max(0.5 * linesPerRow, measure))
        game.log(String(format: "moved %.2f rows, %.2f lines a row", rowsMoved, measure))
        if depths != nil, !tookBack {
          // Taken when like the measure trusted, or like the one before, as two alike in a row
          // are a change in the wheel. Otherwise it may only shorten turns, which leave more
          // rows read on screen: a scroll that met the list's end, or that the game took
          // short, measures more lines a row than there are.
          let like = { (other: Double?) in other.map { abs(measure / $0 - 1) < 0.1 } ?? false }
          if like(lastMeasure) || like(trusted) {
            trusted = measure
            linesPerRow = measure
          } else {
            linesPerRow = min(trusted ?? linesPerRow, bounded)
          }
          lastMeasure = measure
        } else {
          linesPerRow = bounded
        }
      }
      if tookBack {
        // The scroll went past every row read, so it moved more rows than those below `top`:
        // fewer lines next time, or it would only go past them again.
        let most = Double(lines) / Double(max(1, result!.rows - top))
        linesPerRow = max(1, min(linesPerRow, 0.8 * most))
      }
      result!.linesPerRow = linesPerRow
      top = placed
      screen = next

      // The rows below it, those not read yet, in order.
      var added = false
      rows: for (offset, row) in screen.rows.enumerated() where top + offset >= result!.rows {
        guard top + offset == result!.rows else {
          result!.finish(.lostTrack("A row was skipped."))
          return
        }
        switch try await read(
          row, fullRowBelow: hasFullRow(screen.rows[(offset + 1)...]), of: game, into: &result)
        {
        case .ended: return
        case .added: added = true
        case .notTheEnd:
          screen.rows = Array(screen.rows[..<offset])
          break rows
        case .lastRow(let cards):
          pending = (row, cards)
          screen.rows = Array(screen.rows[..<offset])
          break rows
        }
      }
      idle = added ? 0 : idle + 1
      if idle >= 4 {
        result!.finish(.lostTrack("Scrolling found no new rows."))
        return
      }
    }
  }

  /// Which row read `row` is, clicking as few of its tiles as settle it. Three first, then one
  /// at a time, checked against the rows within two of `expected`: it's settled when just one
  /// of those agrees, on three tiles or more, and none disagrees. A row further off, or one not
  /// read yet, would have to share three identical pieces in the same places to pass for it.
  /// Otherwise the whole row is read and checked against every row read.
  /// `strictly` clicks every tile before settling it, for a row expected not to have been read.
  ///
  /// Tiles labelled above `highest` aren't clicked: in a walk resumed partway down the list, the
  /// tiles before where it started, which it didn't read and whose click could change them.
  @MainActor private static func locate(
    _ row: [Tile], near expected: Int, in stitch: InventoryStitch, strictly: Bool = false,
    game: some InventoryStitchGame, highest: Int? = nil
  ) async throws -> Int? {
    let tiles = row.filter { !$0.vacant }
    let order = tiles.indices.filter { index in
      guard let highest, let label = tiles[index].label else { return true }
      return label <= highest
    }
    guard !order.isEmpty, stitch.rows > 0 else { return nil }
    let nearby = (max(0, expected - 2)...max(0, expected + 2)).filter { $0 < stitch.rows }
    var seen: [Card?] = Array(repeating: nil, count: tiles.count)
    // How many tiles row `index` agrees on; nil when it disagrees on one, or has none there.
    func agreeing(_ index: Int) -> Int? {
      var count = 0
      for (column, card) in seen.enumerated() {
        guard let key = card?.key else { continue }
        let position = index * stitch.columns + column
        // A tile where the row read has none can't be the same row.
        guard position < stitch.cards.count else { return nil }
        guard let known = stitch.cards[position].key else { continue }
        guard known == key else { return nil }
        count += 1
      }
      return count
    }
    var clicked = 0
    while !strictly, clicked < order.count {
      let batch = Array(
        order[clicked..<(clicked + min(clicked == 0 ? 3 : 1, order.count - clicked))])
      let cards = try await game.look(batch.map { tiles[$0] })
      for (index, card) in zip(batch, cards) { seen[index] = card }
      clicked += batch.count
      let fits = nearby.filter { agreeing($0) != nil }
      if fits.count == 1, let only = fits.first, (agreeing(only) ?? 0) >= min(3, order.count) {
        return only
      }
      if fits.isEmpty { break }
    }
    if clicked < order.count {
      let rest = Array(order[clicked...])
      let cards = try await game.look(rest.map { tiles[$0] })
      for (index, card) in zip(rest, cards) { seen[index] = card }
    }
    return stitch.place(seen.map { $0 ?? .unread }, near: expected)
  }

  /// What came of reading a row.
  private enum RowOutcome: Equatable {
    case added
    /// At a piece below the minimum, or at the end of the list.
    case ended
    /// Vacant tiles in a row that can't be the list's last, so nothing was added.
    case notTheEnd
    /// Vacant tiles in a row that looks like the list's last, with the cards of its others,
    /// not added yet: vacant tiles misjudged in the lowest row shown would look the same.
    case lastRow([Card])
  }

  /// Adds the list's last row and ends the scan, the end seen.
  private static func end(_ row: [Tile], _ cards: [Card], into result: inout InventoryStitch?) {
    for (tile, card) in zip(row.filter { !$0.vacant }, cards) {
      guard result!.add(card, label: tile.label) else { return }
    }
    result!.finish(.endOfList, endSeen: true)
  }

  private static func hasFullRow(_ rows: ArraySlice<[Tile]>) -> Bool {
    rows.contains { !$0.contains(where: \.vacant) }
  }

  /// Reads a row into the stitch, to a piece below the minimum. `fullRowBelow` when the screen
  /// shows a row with no vacant tile under it.
  ///
  /// The list fills its last row from the left, and no full row follows it. A row with vacant
  /// tiles anywhere else, or with a full row below it, or none of whose other tiles has a card
  /// to read, isn't the end: something pale under the grid fell on the rows' spacing, or a tile
  /// was misjudged. That row is left for the next screen, unadded, rather than end the scan.
  /// One that could be the end is handed back to be borne out.
  /// The first `skip` tiles that aren't vacant are taken as unread without a click.
  @MainActor private static func read(
    _ row: [Tile], skipping skip: Int = 0, fullRowBelow: Bool, of game: some InventoryStitchGame,
    into result: inout InventoryStitch?
  ) async throws -> RowOutcome {
    let tiles = row.filter { !$0.vacant }
    let skipped = min(skip, tiles.count)
    let cards =
      Array(repeating: Card.unread, count: skipped)
      + (skipped < tiles.count ? try await game.read(Array(tiles[skipped...])) : [])
    // A tile the app didn't take ends the list there, vacant tiles or not.
    if cards.contains(.boundary) {
      for (tile, card) in zip(tiles, cards) {
        guard result!.add(card, label: tile.label) else { return .ended }
      }
    }
    let ends = tiles.count < row.count
    if ends {
      let filledFromLeft = row.drop { !$0.vacant }.allSatisfy(\.vacant)
      let cardsRead = cards.filter { $0 != .unread }.count
      guard filledFromLeft, !fullRowBelow, cardsRead > 0 else {
        game.log(
          "row \(result!.rows) has vacant tiles but isn't the end of the list (vacant "
            + "\(row.indices.filter { row[$0].vacant }), full row below \(fullRowBelow), "
            + "cards read \(cardsRead)); left for the next screen")
        return .notTheEnd
      }
      return .lastRow(cards)
    }
    for (tile, card) in zip(tiles, cards) {
      guard result!.add(card, label: tile.label) else { return .ended }
    }
    return .added
  }
}
