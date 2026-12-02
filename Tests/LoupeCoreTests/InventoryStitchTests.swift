import Foundation
import LoupeCore
import Testing

/// A flower whose CRIT Rate rolled at every upgrade. Set names are letters only, since the set
/// key drops everything else.
private func piece(_ index: Int, level: Int) throws -> Artifact {
  var name = ""
  var value = index
  repeat {
    name.append(Character(UnicodeScalar(UInt8(97 + value % 26))))
    value /= 26
  } while value > 0
  let rolls = 1 + level / 4
  return try Artifact(
    setName: "Set " + name, slot: .flower, main: .hp, level: level,
    substats: [
      Substat(.critRate, (3.89 * Double(rolls) * 10).rounded() / 10), Substat(.atk, 19.5),
      Substat(.def, 23.2), Substat(.hpPercent, 5.8),
    ])
}

/// The Inventory list as the scan sees it: eight tiles a row, five and a fifth rows on screen,
/// a wheel that scrolls a fraction of a row a line.
@MainActor private final class Game: InventoryStitchGame {
  static let columns = 8
  static let visible = 5.2

  var pieces: [Artifact]
  /// The first row on screen, in rows from the top, fractional mid-scroll.
  var position: Double
  var rowsPerLine = 0.098
  /// The wheel's lines go the other way.
  var reversed = false
  /// Scrolls down, counted from 1, that don't move the list, as while the game loads more.
  var stalls: Set<Int> = []
  /// Scrolls down, counted from 1, that go three times as far.
  var overshoots: Set<Int> = []
  /// Pieces read as one to three stars, and pieces whose card can't be read.
  var lowRarity: Set<Int> = []
  var unreadable: Set<Int> = []
  /// Labels read wrong, by piece.
  var labels: [Int: Int] = [:]
  /// Under the last row shown, a row of tiles that aren't: the pale buttons in the bar under
  /// the grid, falling on the rows' spacing. The first five pass for tiles and the rest for
  /// vacant, and a click on one brings up no card.
  var ghostRow = false
  /// Pieces whose tile is judged vacant the first time a screen shows it.
  var falseVacant: Set<Int> = []
  /// How many screens misjudge them before they're judged right.
  var falseVacantScreens = 1
  private(set) var ghostClicks = 0
  /// Pieces from this one on are past the part of the list wanted, as a Strongbox's locked ones.
  var boundary: Int?
  /// Wants nothing more once this many pieces are read.
  var doneAfter: Int?
  var done: Bool { doneAfter.map { reads.count >= $0 } ?? false }
  /// Pieces clicked to find the place, and those read to add.
  private(set) var looks: [Int] = []
  /// Scales each scroll down, from 1 up, to vary how far the wheel goes.
  var jitter: ((Int) -> Double)?
  /// Whether a screen tells how far its first row sits below the top, as the app's do.
  var tellsDepth = true
  /// Room above the first row at the top of the list, in rows, as under the game's bar.
  var headroom = 0.0
  /// A move shorter than this, in rows, isn't seen, as the app's picture difference misses it.
  var unseenMove = 0.15
  /// Each screen's first row and its depth, and the rows read when it was shown.
  private(set) var shown: [(first: Int, depth: Double, rowsRead: Int)] = []
  private(set) var scrollsDown = 0
  /// Whether the app measures how far a scroll went, and how far the last one did.
  var measures = false
  private(set) var lastScrollRows: Double?
  /// The lines of each scroll down, by its count from 1.
  private(set) var turns: [Int: Int] = [:]
  private(set) var pauses = 0
  private(set) var reads: [Int] = []
  private(set) var lines: [String] = []

  init(_ pieces: [Artifact], position: Double = 0) {
    self.pieces = pieces
    self.position = position
  }

  var rowCount: Int { (pieces.count + Self.columns - 1) / Self.columns }
  var bottom: Double { max(0, Double(rowCount) - Self.visible + headroom) }
  /// Where the highest row that shows whole can be, in rows from the top.
  var limit: Double { position - headroom }

  func screen() async throws -> InventoryStitch.Screen? {
    let first = Int(limit.rounded(.up))
    let rows = (first..<rowCount).filter { Double($0 + 1) <= limit + Self.visible + 1e-9 }
    shown.append((first, Double(first) - limit, Set(reads).count / Self.columns))
    let misjudged = falseVacant
    falseVacantScreens -= 1
    if falseVacantScreens <= 0 {
      falseVacant.subtract(
        rows.flatMap { row in (0..<Self.columns).map { row * Self.columns + $0 } })
    }
    var shown = rows.map { row in
      (0..<Self.columns).map { column in
        let index = row * Self.columns + column
        let present = index < pieces.count
        return InventoryStitch.Tile(
          point: CGPoint(x: Double(column), y: Double(row)),
          label: present ? labels[index] ?? pieces[index].level : nil,
          vacant: !present || misjudged.contains(index))
      }
    }
    if ghostRow {
      shown.append(
        (0..<Self.columns).map { column in
          InventoryStitch.Tile(point: CGPoint(x: Double(column), y: -1), vacant: column >= 5)
        })
    }
    return InventoryStitch.Screen(
      rows: shown, depth: tellsDepth && !rows.isEmpty ? Double(first) - limit : nil)
  }

  func read(_ tiles: [InventoryStitch.Tile]) async throws -> [InventoryStitch.Card] {
    tiles.map { tile in
      if tile.point.y < 0 {
        ghostClicks += 1
        return .unread
      }
      // A click only lands on a tile on screen.
      let row = Int(tile.point.y)
      precondition(Double(row) >= limit - 1e-9 && Double(row + 1) <= limit + Self.visible + 1e-9)
      let index = row * Self.columns + Int(tile.point.x)
      reads.append(index)
      if let boundary, index >= boundary { return .boundary }
      if unreadable.contains(index) { return .unread }
      let piece = pieces[index]
      if lowRarity.contains(index) {
        return .other(key: "low " + piece.cardKey, level: piece.level)
      }
      return .read(piece)
    }
  }

  func look(_ tiles: [InventoryStitch.Tile]) async throws -> [InventoryStitch.Card] {
    let before = reads.count
    let cards = try await read(tiles)
    looks += reads[before...]
    reads.removeLast(reads.count - before)
    return cards
  }

  func scroll(_ lines: Int) async throws -> Bool {
    let down = reversed ? lines > 0 : lines < 0
    var move = Double(abs(lines)) * rowsPerLine * (down ? 1 : -1)
    if down {
      scrollsDown += 1
      turns[scrollsDown] = abs(lines)
      if stalls.contains(scrollsDown) { return false }
      if overshoots.contains(scrollsDown) { move *= 3 }
      if let jitter { move *= jitter(scrollsDown) }
    }
    let before = position
    position = min(bottom, max(0, position + move))
    // As on the game's pictures: a move of a row and a half measures clearly, three rows don't.
    lastScrollRows =
      measures ? (abs(position - before) <= 2.5 ? abs(position - before) : .infinity) : nil
    return abs(position - before) >= unseenMove
  }

  func pause(_ seconds: Double) async throws { pauses += 1 }
  func log(_ line: String) { lines.append(line) }
}

@MainActor private func scan(_ game: Game) async -> InventoryStitch {
  let (stitch, error) = await InventoryStitch.scan(game)
  #expect(error == nil)
  return stitch
}

@MainActor @Test func aScanReadsEveryLevelledPieceOnceAndStopsAtTheFirstPlusZero() async throws {
  let pieces =
    try (0..<30).map { try piece($0, level: 20) } + (30..<71).map { try piece($0, level: 16) }
    + (71..<140).map { try piece($0, level: 0) }
  for rowsPerLine in [0.07, 0.098, 0.13] {
    let game = Game(pieces)
    game.rowsPerLine = rowsPerLine
    let stitch = await scan(game)
    #expect(stitch.ending == .belowMinimum)
    #expect(stitch.artifacts == Array(pieces.prefix(71)))
    #expect(stitch.coveredLevels == Set(1...20))
    // Each screen after the first looks at three tiles it read before to find its place; the
    // first +0 is clicked but not kept. A wheel well off the guess lands the first turns or
    // two off their aim, until two measures agree, and those screens' first rows are looked
    // at whole.
    let screens = game.lines.filter { $0.hasPrefix("first row shown") }.count
    #expect(game.reads.count - stitch.cards.count == 1)
    let whole = rowsPerLine == 0.098 ? 0 : 2
    #expect(
      game.looks.count <= 3 * screens + whole * (Game.columns - 3), "\(game.looks.count) \(screens)"
    )
    #expect(game.looks.count >= 3 * screens)
  }
}

/// Measured to a fraction of a row, each scroll after the first brings the last two rows read
/// to just below the top, so every screen shows five rows whole and three of them new. Judged
/// in whole rows, a wheel line a little more than a tenth of a row creeps the rows up until the
/// top one slips under the bar, as in the game, and that screen brings two.
@MainActor @Test func aimedScrollsLeaveTwoRowsReadJustBelowTheTop() async throws {
  let pieces =
    try (0..<400).map { try piece($0, level: 20) } + (400..<420).map { try piece($0, level: 0) }
  var screens: [Bool: Int] = [:]
  for tellsDepth in [true, false] {
    let game = Game(pieces)
    game.rowsPerLine = 0.1027
    game.headroom = 0.12
    game.tellsDepth = tellsDepth
    let stitch = await scan(game)
    #expect(stitch.artifacts == Array(pieces.prefix(400)))
    screens[tellsDepth] = game.shown.count
    guard tellsDepth else { continue }
    // The first screen, looked at twice, then the first scroll's, sized by a guess; then each
    // aimed one, but the last, which meets the list's end. Rounding to a whole line is half a
    // line off at most.
    let aimed = game.shown.dropFirst(3).dropLast()
    #expect(aimed.count >= 12)
    for screen in aimed {
      #expect(screen.first == screen.rowsRead - 2, "\(game.shown)")
      #expect(abs(screen.depth - aimedClearance) < 0.06, "\(game.shown)")
    }
    #expect(!game.lines.contains { $0.contains("unknown") })
  }
  #expect(screens[true]! < screens[false]!)
}

/// The clearance the scan aims for, as `InventoryStitch` sets it.
private let aimedClearance = 0.15

/// Four hundred +20 pieces, each odd row starting with the first three of the even row after
/// it, then twenty +0.
@MainActor private func piecesSharingWithTheRowBefore() throws -> [Artifact] {
  var pieces = try (0..<400).map { try piece($0, level: 20) }
  for row in stride(from: 1, to: 49, by: 2) {
    for column in 0..<3 {
      pieces[(row + 1) * Game.columns + column] = pieces[row * Game.columns + column]
    }
  }
  return try pieces + (400..<420).map { try piece($0, level: 0) }
}

/// A first turn the game takes short measures more lines a row than there are. Taken at its
/// word, the next turn would go too far, onto a row not read that shares pieces with the last
/// read; it may only shorten turns until a second measure agrees.
@MainActor @Test func aShortFirstTurnDoesntLengthenTheNext() async throws {
  let pieces = try piecesSharingWithTheRowBefore()
  for short in [0.6, 0.7, 0.8] {
    let game = Game(pieces)
    game.rowsPerLine = 0.1027
    game.headroom = 0.12
    // The first scroll down is the probe for which way is down.
    game.jitter = { $0 == 2 ? short : 1 }
    let stitch = await scan(game)
    #expect(stitch.cards.count == 400)
    #expect(stitch.artifacts == Array(pieces.prefix(400)))
    // The next turn goes by the lines a row guessed, not more.
    let next = try #require(game.turns[3])
    #expect(next <= 33, "\(game.turns)")
  }
}

/// A turn more than a row longer than measured leaves no row read on screen. The row shown
/// first then shares three pieces with the last row read, so three clicks would take it for
/// that row and skip a row. Landing off its aim, it's checked on every tile, found not read,
/// and the turn taken back.
@MainActor @Test func aRowSharingPiecesWithTheLastReadIsntTakenForIt() async throws {
  let pieces = try piecesSharingWithTheRowBefore()
  for long in 4..<8 {
    let game = Game(pieces)
    game.rowsPerLine = 0.1027
    game.headroom = 0.12
    // One turn of three rows goes 1.8 rows too far: the row shown first is two past the last
    // read, at a depth a fifth of a row off the aim, so it's expected to be a row read.
    game.jitter = { $0 == long ? 1.6 : 1 }
    let stitch = await scan(game)
    #expect(stitch.ending == .belowMinimum)
    #expect(stitch.cards.count == 400)
    #expect(stitch.artifacts == Array(pieces.prefix(400)))
    #expect(game.lines.contains { $0.contains("unknown") })
  }
}

/// A measure off from the one trusted, as a turn the game took short, doesn't size the next
/// turn: that goes by the measure trusted, and lands where it was expected.
@MainActor @Test func aMeasureUnlikeTheOneTrustedDoesntSizeTheNextTurn() async throws {
  let pieces =
    try (0..<400).map { try piece($0, level: 20) } + (400..<420).map { try piece($0, level: 0) }
  let game = Game(pieces)
  game.rowsPerLine = 0.1027
  game.headroom = 0.12
  game.jitter = { $0 == 5 ? 0.73 : 1 }
  let stitch = await scan(game)
  #expect(stitch.artifacts == Array(pieces.prefix(400)))
  // Only the short turn lands short, and the last, which meets the list's end.
  #expect(landedOff(game).count == 1, "\(game.lines)")
}

/// A wheel that turns far slower from some turn on, beyond what one measure may change, is
/// taken at its new rate once two measures agree on it.
@MainActor @Test func aLastingChangeInTheWheelIsTakenOnceBorneOut() async throws {
  let pieces =
    try (0..<400).map { try piece($0, level: 20) } + (400..<420).map { try piece($0, level: 0) }
  let game = Game(pieces)
  game.rowsPerLine = 0.1027
  game.headroom = 0.12
  game.jitter = { $0 >= 6 ? 0.4 : 1 }
  let stitch = await scan(game)
  #expect(stitch.artifacts == Array(pieces.prefix(400)))
  #expect(landedOff(game).count <= 3, "\(game.lines)")
  // The sixth turn measures the new rate and the seventh bears it out; only the eighth goes
  // by it, more than twice as many lines.
  let lines = (2...10).map { game.turns[$0] ?? 0 }
  #expect(lines.prefix(6).allSatisfy { $0 < 40 }, "\(lines)")
  #expect(lines[6] > 60, "\(lines)")
}

/// Placements, but the last, that weren't where they were expected.
@MainActor private func landedOff(_ game: Game) -> [String] {
  game.lines.filter { $0.hasPrefix("first row shown") }.dropLast().filter { line in
    let numbers = line.split(whereSeparator: { !$0.isNumber })
    return numbers.count != 2 || numbers[0] != numbers[1]
  }
}

/// A list that looks like it ends under the first rows read is borne out by a turn the app can
/// see move, a row at least: a turn of a line moves the list too little to tell, and would end
/// the scan there as if the list had.
@MainActor @Test func aTurnThatBearsOutTheEndMovesTheListVisibly() async throws {
  let pieces =
    try (0..<100).map { try piece($0, level: 20) } + (100..<120).map { try piece($0, level: 0) }
  let game = Game(pieces)
  game.headroom = 0.12
  // The first screen's last three rows look short, so its third looks like the list's last.
  // The scan looks at the first screen twice.
  game.falseVacant = Set((2..<5).flatMap { row in (5..<8).map { row * Game.columns + $0 } })
  game.falseVacantScreens = 2
  let stitch = await scan(game)
  #expect(stitch.ending == .belowMinimum)
  #expect(stitch.artifacts == Array(pieces.prefix(100)))
}

@MainActor @Test func aBoundaryEndsTheScanAndFindingThePlaceOnlyLooks() async throws {
  // The Strongbox's +0 pieces, then locked ones.
  let pieces = try (0..<100).map { try piece($0, level: 0) }
  let game = Game(pieces)
  game.boundary = 70
  let (stitch, error) = await InventoryStitch.scan(game, minimumLevel: 0)
  #expect(error == nil)
  #expect(stitch.ending == .boundary)
  #expect(stitch.ending?.isComplete == true)
  #expect(stitch.artifacts == Array(pieces.prefix(70)))
  // Every piece before the boundary is read once; the tiles clicked to find the place after a
  // scroll are only looked at.
  #expect(game.reads.filter { $0 < 70 } == Array(0..<70))
  #expect(!game.looks.isEmpty)
  #expect(game.looks.allSatisfy { $0 < 70 })
}

@MainActor @Test func aGameThatWantsNoMoreEndsTheScanBeforeItScrolls() async throws {
  let pieces = try (0..<100).map { try piece($0, level: 0) }
  let game = Game(pieces)
  // Full once the first screen's whole rows are read.
  game.doneAfter = 5 * Game.columns
  let (stitch, error) = await InventoryStitch.scan(game, minimumLevel: 0)
  #expect(error == nil)
  #expect(stitch.ending == .boundary)
  #expect(stitch.artifacts == Array(pieces.prefix(5 * Game.columns)))
  #expect(game.looks.isEmpty)
  #expect(game.scrollsDown == 1)  // only the probe for which way is down
}

@MainActor @Test func aBoundaryInARowWithVacantTilesStillEndsTheScan() async throws {
  // The last row is short, so it has vacant tiles; the boundary falls inside it.
  let pieces = try (0..<20).map { try piece($0, level: 0) }
  let game = Game(pieces)
  game.boundary = 18
  let (stitch, error) = await InventoryStitch.scan(game, minimumLevel: 0)
  #expect(error == nil)
  #expect(stitch.ending == .boundary)
  #expect(stitch.artifacts == Array(pieces.prefix(18)))
}

@MainActor @Test func identicalCardsInDifferentTilesAreSeparatePieces() async throws {
  var pieces = try (0..<60).map { try piece($0, level: 20) }
  let copy = try piece(3, level: 20)
  // Beside each other, far apart, and a whole row of them, twice over.
  for index in [4, 5, 30] + Array(40..<48) + Array(48..<56) { pieces[index] = copy }
  pieces += try (60..<80).map { try piece($0, level: 0) }
  let game = Game(pieces)
  let stitch = await scan(game)
  #expect(stitch.ending == .belowMinimum)
  #expect(stitch.artifacts == Array(pieces.prefix(60)))
}

@MainActor @Test func aScrollTheGameIgnoresIsWaitedOut() async throws {
  let pieces =
    try (0..<100).map { try piece($0, level: 20) } + (100..<120).map { try piece($0, level: 0) }
  let game = Game(pieces)
  game.stalls = [2, 3, 6]
  let stitch = await scan(game)
  #expect(stitch.ending == .belowMinimum)
  #expect(stitch.artifacts == Array(pieces.prefix(100)))
  #expect(game.pauses == 3)
}

@MainActor @Test func aScrollThatGoesTooFarIsTakenBack() async throws {
  let pieces =
    try (0..<120).map { try piece($0, level: 20) } + (120..<140).map { try piece($0, level: 0) }
  let game = Game(pieces)
  game.overshoots = [2, 4]
  let stitch = await scan(game)
  #expect(stitch.ending == .belowMinimum)
  #expect(stitch.artifacts == Array(pieces.prefix(120)))
  #expect(game.lines.contains { $0.contains("unknown") })
}

@MainActor @Test func aListNotAtTheTopIsntScanned() async throws {
  let pieces = try (0..<100).map { try piece($0, level: 20) }
  let game = Game(pieces, position: 3.4)
  let stitch = await scan(game)
  guard case .lostTrack(let reason) = stitch.ending else {
    Issue.record("Expected to stop, got \(String(describing: stitch.ending))")
    return
  }
  #expect(reason.contains("top"))
  #expect(stitch.cards.isEmpty)
  #expect(abs(game.position - 3.4) < 1e-9)
}

@MainActor @Test func aReversedWheelIsLearnedAtTheTop() async throws {
  let pieces =
    try (0..<70).map { try piece($0, level: 12) } + (70..<90).map { try piece($0, level: 0) }
  let game = Game(pieces)
  game.reversed = true
  let stitch = await scan(game)
  #expect(stitch.ending == .belowMinimum)
  #expect(stitch.artifacts == Array(pieces.prefix(70)))
}

@MainActor @Test func aListThatFitsOnOneScreenEndsWhereItsSeenToEnd() async throws {
  let pieces = try (0..<21).map { try piece($0, level: 8) }
  let stitch = await scan(Game(pieces))
  #expect(stitch.ending == .endOfList)
  #expect(stitch.endSeen)
  #expect(stitch.artifacts == pieces)
  #expect(stitch.coveredLevels == Set(0...20))
}

@MainActor @Test func aLongListEndsAtItsLastTile() async throws {
  let ragged = try (0..<75).map { try piece($0, level: 20) }
  let stitch = await scan(Game(ragged))
  #expect(stitch.ending == .endOfList)
  #expect(stitch.endSeen)
  #expect(stitch.artifacts == ragged)
  // A last row that's full shows no vacant tile: the end is where scrolling stops.
  let full = try (0..<80).map { try piece($0, level: 20) }
  let game = Game(full)
  let fullStitch = await scan(game)
  #expect(fullStitch.ending == .endOfList)
  #expect(!fullStitch.endSeen)
  #expect(fullStitch.artifacts == full)
  #expect(game.pauses == 3)
  #expect(fullStitch.coveredLevels.isEmpty)
}

@MainActor @Test func lowRaritiesAndUnreadCardsKeepTheirPlace() async throws {
  let pieces =
    try (0..<20).map { try piece($0, level: 20) } + (20..<40).map { try piece($0, level: 12) }
    + (40..<60).map { try piece($0, level: 0) }
  let game = Game(pieces)
  game.lowRarity = [21, 33]
  game.unreadable = [25]
  let stitch = await scan(game)
  #expect(stitch.ending == .belowMinimum)
  #expect(stitch.others == 2)
  #expect(stitch.missed == 1)
  #expect(stitch.cards.count == 40)
  #expect(stitch.artifacts.count == 37)
  // The unread +12 leaves +12 out; the rest down to +1 are covered.
  #expect(stitch.coveredLevels == Set(1...20).subtracting([12]))
}

@MainActor @Test func aPlusZeroCardUnderAHigherLabelDoesntEndTheScan() async throws {
  let pieces =
    try (0..<20).map { try piece($0, level: 20) } + (20..<30).map { try piece($0, level: 8) }
    + (30..<50).map { try piece($0, level: 0) }
  var misread = pieces
  // The card of tile 24 reads +0, but its label +8.
  misread[24] = try piece(24, level: 0)
  let game = Game(misread)
  game.labels = [24: 8]
  let stitch = await scan(game)
  #expect(stitch.ending == .belowMinimum)
  #expect(stitch.cards.count == 30)
  #expect(stitch.cards[24] == .unread)
}

@MainActor @Test func aScanNeverSkipsOrRepeatsARowHoweverTheWheelGoes() async throws {
  var seed: UInt64 = 11
  func random() -> Double {
    seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
    return Double(seed >> 11) / Double(1 << 53)
  }
  var copies = try (0..<150).map { try piece($0, level: 20 - $0 / 10) }
  // Identical copies here and there, a whole row of them among them.
  for index in [7, 8, 50, 51, 52] + Array(80..<88) { copies[index] = copies[6] }
  let pieces = try copies + (150..<170).map { try piece($0, level: 0) }
  var finished = 0
  for _ in 0..<40 {
    let game = Game(pieces)
    game.rowsPerLine = 0.06 + 0.08 * random()
    // Stalls a game gets over within the scan's waits: never four turns in a row.
    var stalls: [Int] = []
    for turn in 1...30 where random() < 0.15 {
      if !(stalls.suffix(3) == [turn - 3, turn - 2, turn - 1]) { stalls.append(turn) }
    }
    let overshoots = (1...30).filter { _ in random() < 0.1 }
    game.stalls = Set(stalls)
    game.overshoots = Set(overshoots)
    let scales = (0..<200).map { _ in 0.7 + 0.6 * random() }
    game.jitter = { scales[$0 % scales.count] }
    let stitch = await scan(game)
    // Whatever happens, what it read is the list from the top, in order.
    #expect(stitch.artifacts == Array(pieces.prefix(stitch.artifacts.count)))
    if stitch.ending == .belowMinimum {
      finished += 1
      #expect(stitch.artifacts.count == 150)
    }
  }
  #expect(finished >= 36)
}

@MainActor @Test func paleButtonsUnderTheGridDontEndTheList() async throws {
  // As in a scan that stopped among the +16 pieces: what passes for a row under the grid, with
  // tiles that bring up no card and tiles that look vacant.
  let pieces =
    try (0..<40).map { try piece($0, level: 20) } + (40..<130).map { try piece($0, level: 16) }
    + (130..<150).map { try piece($0, level: 0) }
  let game = Game(pieces)
  game.ghostRow = true
  let stitch = await scan(game)
  #expect(stitch.ending == .belowMinimum)
  #expect(stitch.artifacts == Array(pieces.prefix(130)))
  #expect(stitch.missed == 0)
  #expect(stitch.coveredLevels == Set(1...20))
  #expect(game.ghostClicks > 0)
  #expect(game.lines.contains { $0.contains("isn't the end of the list") })

  // The list's real end still ends it, with the same row under it.
  let ragged = try (0..<75).map { try piece($0, level: 20) }
  let end = Game(ragged)
  end.ghostRow = true
  let ended = await scan(end)
  #expect(ended.ending == .endOfList)
  #expect(ended.endSeen)
  #expect(ended.artifacts == ragged)
}

@MainActor @Test func tilesMisjudgedVacantMidListDontEndIt() async throws {
  let pieces =
    try (0..<100).map { try piece($0, level: 20) } + (100..<120).map { try piece($0, level: 0) }
  // The last two of a row with full rows under it, the middle of another, the last three of a
  // row first read on the second screen, with full rows under it, and the last two of the
  // lowest row on that screen, with none under it.
  for misjudged: Set<Int> in [[22, 23], [12], [45, 46, 47], [62, 63]] {
    let game = Game(pieces)
    game.falseVacant = misjudged
    let stitch = await scan(game)
    #expect(stitch.ending == .belowMinimum)
    #expect(stitch.artifacts == Array(pieces.prefix(100)))
    #expect(stitch.missed == 0)
  }
}

@MainActor @Test func aRowLikeAnotherInTwoPlacesIsntTakenForIt() async throws {
  // A scroll that goes too far shows row 5 first, whose first two pieces are copies of row
  // 3's, near where row 3 should be.
  var pieces = try (0..<75).map { try piece($0, level: 20) }
  pieces[40] = pieces[24]
  pieces[41] = pieces[25]
  let game = Game(pieces)
  game.overshoots = [2]
  let stitch = await scan(game)
  #expect(stitch.ending == .endOfList)
  #expect(stitch.endSeen)
  #expect(stitch.artifacts == pieces)
}

@MainActor @Test func aWheelFasterThanGuessedStillGetsThere() async throws {
  // Twice the rows a line it guesses: every first scroll goes past the rows read.
  let pieces =
    try (0..<120).map { try piece($0, level: 20) } + (120..<140).map { try piece($0, level: 0) }
  let game = Game(pieces)
  game.rowsPerLine = 0.2
  let stitch = await scan(game)
  #expect(stitch.ending == .belowMinimum)
  #expect(stitch.artifacts == Array(pieces.prefix(120)))
}

@MainActor @Test func aRowWhoseTilesBringUpNoCardIsntTheEnd() async throws {
  // A last row whose cards weren't read can't show the list ends there: the scan stops where
  // scrolling does, without claiming it saw the end.
  let pieces = try (0..<21).map { try piece($0, level: 8) }
  let game = Game(pieces)
  game.unreadable = Set(16..<21)
  let stitch = await scan(game)
  #expect(stitch.ending == .endOfList)
  #expect(!stitch.endSeen)
  #expect(stitch.artifacts == Array(pieces.prefix(16)))
}

@Test func aRowIsPlacedByItsCards() throws {
  var stitch = InventoryStitch(columns: 4)
  let a = try (0..<4).map { InventoryStitch.Card.read(try piece($0, level: 20)) }
  let b = try (4..<8).map { InventoryStitch.Card.read(try piece($0, level: 20)) }
  for card in a + b + a { stitch.add(card) }
  #expect(stitch.place(b, near: nil) == 1)
  // Two rows alike: the one nearer where the scroll should have gone.
  #expect(stitch.place(a, near: nil) == nil)
  #expect(stitch.place(a, near: 2) == 2)
  #expect(stitch.place(a, near: 0) == 0)
  // An unread card matches anything, but two must agree.
  #expect(stitch.place([.unread, b[1], b[2], .unread], near: nil) == 1)
  #expect(stitch.place([.unread, .unread, .unread, b[3]], near: nil) == nil)
  // A row past everything read isn't anywhere.
  let c = try (8..<12).map { InventoryStitch.Card.read(try piece($0, level: 20)) }
  #expect(stitch.place(c, near: 3) == nil)
}

@MainActor @Test func aScanIncludingPlusZeroReadsToTheEndOfTheList() async throws {
  let pieces =
    try (0..<60).map { try piece($0, level: 20) } + (60..<75).map { try piece($0, level: 0) }
  let (stitch, error) = await InventoryStitch.scan(Game(pieces), minimumLevel: 0)
  #expect(error == nil)
  #expect(stitch.ending == .endOfList)
  #expect(stitch.endSeen)
  #expect(stitch.artifacts == pieces)
  #expect(stitch.coveredLevels == Set(0...20))
  #expect(stitch.unsettledLevels.isEmpty)
}

@Test func aPlusZeroCardUnderALevelledLabelIsUnreadWhenPlusZeroIsRead() throws {
  var stitch = InventoryStitch(columns: 8, minimumLevel: 0)
  stitch.add(.read(try piece(1, level: 4)), label: 4)
  stitch.add(.read(try piece(2, level: 0)), label: 1)
  stitch.add(.read(try piece(3, level: 0)), label: 0)
  stitch.add(.read(try piece(4, level: 0)))
  #expect(stitch.cards.map(\.level) == [4, nil, 0, 0])
}

@Test func onlyAScanThatRanToItsEndLeavesLevelsUnsettled() throws {
  var full = InventoryStitch(columns: 8, minimumLevel: 0)
  full.add(.read(try piece(1, level: 4)))
  full.add(.read(try piece(2, level: 0)))
  // Stopped scrolling with no vacant tile: the last level isn't covered, but the scan ended.
  full.finish(.endOfList)
  #expect(full.coveredLevels == Set(1...20))
  #expect(full.unsettledLevels == [0])

  var levelled = InventoryStitch(columns: 8)
  levelled.add(.read(try piece(1, level: 4)))
  levelled.add(.read(try piece(2, level: 0)))
  #expect(levelled.ending == .belowMinimum)
  #expect(levelled.unsettledLevels == [0])

  var stopped = InventoryStitch(columns: 8, minimumLevel: 0)
  stopped.add(.read(try piece(1, level: 4)))
  stopped.finish(.stopped)
  #expect(stopped.unsettledLevels.isEmpty)
}

/// The Strongbox's list sorted by Base EXP: unlocked +0 pieces, unlocked levelled ones, then
/// the locked ones the same way.
private func strongboxList(
  unlockedLevelled: Int, lockedZero: Int = 30, levels: [Int] = [4, 8, 12, 16, 20]
) throws -> (pieces: [Artifact], lockedStart: Int, lockedLevelled: Int) {
  let unlockedZero = 20
  var pieces = try (0..<unlockedZero).map { try piece($0, level: 0) }
  pieces += try (0..<unlockedLevelled).map {
    try piece(unlockedZero + $0, level: levels[$0 * levels.count / unlockedLevelled])
  }
  let lockedStart = pieces.count
  pieces += try (0..<lockedZero).map { try piece(lockedStart + $0, level: 0) }
  let lockedLevelled = pieces.count
  pieces += try (0..<40).map {
    try piece(lockedLevelled + $0, level: levels[$0 * levels.count / 40])
  }
  return (pieces, lockedStart, lockedLevelled)
}

@MainActor @Test func aSeekPassesTheLevelledPiecesByTheirLabelsToTheNextPlusZero() async throws {
  // The locked pieces start at every column, and on rows from the top of a screen to its bottom;
  // the seek's scrolls go as far as they should, twice or three times as far; and the walk's
  // first scroll after it half as far, or up to 2.6 times as far. Some lists have a single row of
  // locked +0 pieces.
  // Where every levelled piece is +4, labels alone can't tell one row from another: the app's
  // measure of the scroll catches one that jumps a single row of locked +0 pieces.
  var cases: [(levelled: Int, lockedZero: Int, seek: Double, resume: Double, allFour: Bool)] = []
  for levelled in 147...171 {
    for (lockedZero, seek, resume, allFour) in [
      (30, 1.0, 1.0, false), (30, 3.0, 1.0, false), (8, 2.0, 1.0, false), (30, 1.0, 2.0, false),
      (30, 1.0, 0.5, false), (8, 2.0, 1.0, true), (8, 3.0, 1.0, true), (30, 1.0, 1.6, false),
      (30, 1.0, 2.6, false),
    ] {
      cases.append((levelled, lockedZero, seek, resume, allFour))
    }
  }
  for (unlockedLevelled, lockedZero, seekFactor, resumeFactor, allFour) in cases {
    let (pieces, lockedStart, lockedLevelled) = try strongboxList(
      unlockedLevelled: unlockedLevelled, lockedZero: lockedZero,
      levels: allFour ? [4] : [4, 8, 12, 16, 20])
    let game = Game(pieces)
    game.measures = allFour
    // The unlocked +0 pieces, up to the first levelled one.
    game.boundary = 20
    let (first, error) = await InventoryStitch.scan(game, minimumLevel: 0)
    #expect(error == nil)
    #expect(first.ending == .boundary)
    #expect(first.down != nil)
    let reads = game.reads.count
    let looks = game.looks.count
    let seekStart = game.scrollsDown
    game.jitter = { $0 > seekStart ? seekFactor : 1 }
    let seek = try await InventoryStitch.seekPlusZero(
      game, down: first.down, linesPerRow: first.linesPerRow)
    guard case .found(let screen, let row, let column) = seek else {
      Issue.record(
        "\(unlockedLevelled) \(lockedZero) \(seekFactor) \(resumeFactor): not found, \(seek)")
      continue
    }
    let tile = screen.rows[row][column]
    #expect(Int(tile.point.y) * Game.columns + Int(tile.point.x) == lockedStart)
    // It clicked nothing.
    #expect(game.reads.count == reads)
    #expect(game.looks.count == looks)

    // The locked +0 pieces, from there to the first locked levelled one.
    let looked = game.looks.count
    let resumeStart = game.scrollsDown
    game.jitter = { $0 == resumeStart + 1 ? resumeFactor : 1 }
    game.boundary = lockedLevelled
    let (locked, lockedError) = await InventoryStitch.scan(
      game, minimumLevel: 0, resumingAt: screen, row: row, column: column, down: first.down,
      linesPerRow: first.linesPerRow)
    #expect(lockedError == nil)
    #expect(
      locked.ending == .boundary,
      "\(unlockedLevelled) \(lockedZero) \(seekFactor) \(resumeFactor) \(String(describing: locked.ending))"
    )
    #expect(locked.artifacts == Array(pieces[lockedStart..<lockedLevelled]))
    // The tiles before it in its row are taken unread without a click, and each locked +0 piece
    // is read once, in order.
    let skipped = lockedStart % Game.columns
    #expect(locked.cards.prefix(skipped).allSatisfy { $0 == .unread })
    #expect(
      game.reads[reads...].filter { $0 < lockedLevelled } == Array(lockedStart..<lockedLevelled))
    // Finding its place clicks none of the levelled pieces before where it started.
    #expect(game.looks[looked...].allSatisfy { $0 >= lockedStart })
  }
}

@MainActor @Test func aSeekWithNoPlusZeroAfterTheLevelledPiecesEndsAtTheEndOfTheList()
  async throws
{
  let pieces =
    try (0..<20).map { try piece($0, level: 0) } + (20..<120).map { try piece($0, level: 8) }
  let game = Game(pieces)
  game.boundary = 20
  let (first, _) = await InventoryStitch.scan(game, minimumLevel: 0)
  let reads = game.reads.count
  let seek = try await InventoryStitch.seekPlusZero(
    game, down: first.down, linesPerRow: first.linesPerRow)
  #expect(seek == .endOfList)
  #expect(game.reads.count == reads)
}

@MainActor @Test func aSeekOnAListThatDoesntScrollLooksOnlyAtWhatShows() async throws {
  // Three rows: +0, levelled, then +0 again.
  let pieces =
    try (0..<10).map { try piece($0, level: 0) } + (10..<14).map { try piece($0, level: 4) }
    + (14..<20).map { try piece($0, level: 0) }
  let game = Game(pieces)
  let seek = try await InventoryStitch.seekPlusZero(game, down: nil, linesPerRow: 10)
  guard case .found(let screen, let row, let column) = seek else {
    Issue.record("not found: \(seek)")
    return
  }
  let tile = screen.rows[row][column]
  #expect(Int(tile.point.y) * Game.columns + Int(tile.point.x) == 14)
  game.labels = [14: 4, 15: 4, 16: 4, 17: 4, 18: 4, 19: 4]
  #expect(try await InventoryStitch.seekPlusZero(game, down: nil, linesPerRow: 10) == .endOfList)
}
