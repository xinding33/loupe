import AppKit
import LoupeCore
import Vision

/// What a Strongbox run keeps track of.
struct StrongboxState {
  var tally = StrongboxTally()
  /// Pieces ticked, as the game last counted them.
  var ticked: Int?
  /// The two lines under the grid that count the offering, in window coordinates.
  var countArea: CGRect?
  /// Why the run stopped at a tile it didn't take.
  var endReason: String?
  /// Saved pieces, which verdicts compare with, and the roles they judge for, as they were when
  /// the run started.
  var pool: [Artifact] = []
  var roles: [CharacterRole] = []
  /// Set while a piece the run ticked to read is neither offered, locked nor unticked: how to
  /// find it, should the run stop there.
  var stray: String?
  /// The top of the card panel, above the strip of offered pieces, which changes with every
  /// tick; and how it looked just before the last tile was clicked, so a card the click didn't
  /// change isn't taken for the tile's own.
  var cardTop: CardView?
  var beforeClick: GrayImage?
  /// The right edge of the grid's text.
  var gridRight = 0.5
  /// A lock was made since the last look for the Hint.
  var hintWatch = false
  /// Locked +0 pieces judged Fodder are unlocked and ticked, as chosen in the Strongbox panel.
  var unlockLocked = false
  /// Since the last unlocked piece, the walk has met locked ones it didn't lock itself, taken
  /// for the start of the locked part of the list.
  var inLocked = false
  /// Past the unlocked levelled pieces, walking the locked ones.
  var lockedPart = false
  /// The walk ended at a levelled piece.
  var reachedLevelled = false
  /// A lock, or an unlock, this run went by with no Hint through the whole wait after it. The
  /// Hint shows on a lock until "Don't show again" is ticked, so it won't show on a later one
  /// either. Unlocks are kept apart: their Hint may be another, not yet seen in the game.
  var hintGone = false
  var unlockHintGone = false
  /// A tile this run ticked whose card was up before the click, so the click didn't change it
  /// and it couldn't be told for the tile's own: kept ticked, to be clicked again once another
  /// tile's card is up. And what to call it should the run stop first.
  var held: InventoryStitch.Tile?
  var heldNote: String?
  /// When the last tile click was released; whether its card was the one up before it, and
  /// that card; and whether the card the last tile taken brought up was read, and another than
  /// before its click: then a tile held back can be clicked again with no card of another's on
  /// its way in.
  var clickedAt: TimeInterval?
  var panelUnchanged = false
  var unchangedCard: InventoryStitch.Card?
  var cardFresh = false
}

/// Ticks Fodder on the Strongbox's Mystic Offering screen and locks the pieces worth keeping.
///
/// One click on an unlocked tile ticks it and shows its card; a click on a ticked or locked tile
/// only shows its card. So every tile the run has finished with is either ticked or locked, and
/// clicking it again to find the run's place after a scroll changes nothing. Every click is
/// checked against the offering's count under the grid; anything unexpected stops the run.
extension InventoryScanner {
  enum StrongboxError: LocalizedError {
    case count
    case unexpectedCount(expected: Int, read: Int)
    case noTick
    case noLockButton
    case lockDidntTake
    case unlockDidntTake
    case cardChanged
    case hint
    case noMinus

    var errorDescription: String? {
      switch self {
      case .count: "Stopped: couldn't read the offering's count under the grid."
      case .unexpectedCount(let expected, let read):
        "Stopped: the offering's count read \(read) where \(expected) was expected."
      case .noTick: "Stopped: a click on a +0 piece didn't tick it."
      case .noLockButton: "Stopped: couldn't find the lock button on the card."
      case .lockDidntTake: "Stopped: locking a piece didn't take."
      case .unlockDidntTake: "Stopped: unlocking a piece didn't take."
      case .cardChanged: "Stopped: the card changed before Loupe could unlock the piece."
      case .hint:
        "Stopped: the game's Hint about locking is up. Tick Don't show again and confirm, which locks or unlocks the piece, then run again."
      case .noMinus: "Stopped: couldn't find the red − to untick a piece."
      }
    }
  }

  // MARK: The run

  func runStrongbox(windowID: CGWindowID, target: AutoPressTarget) async {
    model.banner?("Selecting Strongbox fodder. Move the mouse to stop.")
    progress = "Selecting. Move the mouse or press a key to stop."
    strongbox = StrongboxState()
    strongbox.pool = model.inventory.artifacts
    strongbox.roles = OwnedCharacter.verdictRoles(model.ownedCharacters)
    strongbox.unlockLocked = unlockLockedFodder
    guard let (first, countArea) = await firstStrongboxScreen() else {
      model.finishScan(nil)
      report(
        "Couldn't find the Mystic Offering grid and its count. Open Mystic Offering at a Crafting Bench, then try again."
      )
      return
    }
    prepare(first, windowID: windowID, target: target)
    strongbox.countArea = countArea
    log(
      "count area "
        + [countArea.minX, countArea.minY, countArea.maxX, countArea.maxY].map(format).joined(
          separator: " "))
    guard let start = try? await settledCount(from: -1, within: 1.5) else {
      model.finishScan(nil)
      report(StrongboxError.count.errorDescription ?? "")
      return
    }
    strongbox.ticked = start
    log("ticked at the start: \(start)")
    if strongbox.unlockLocked { log("unlocking locked Fodder") }
    strongbox.gridRight = first.cardLeft
    strongbox.cardTop = CardView(
      area: CGRect(
        x: first.cardLeft, y: 0.03, width: min(0.3, 0.99 - first.cardLeft), height: 0.69))
    if let frame = await model.capture.nextFrame(),
      await Task.detached(operation: { StrongboxReader.showsHint(frame) }).value
    {
      model.finishScan(nil)
      report(StrongboxError.hint.errorDescription ?? "")
      return
    }
    var ending: String
    if start >= Strongbox.capacity {
      // Full already: no scroll or click at all.
      model.finishScan(nil)
      ending = "The offering is already full."
    } else {
      // The +0 pieces: the list lists unlocked pieces first, +0 before levelled, then the locked
      // ones the same way.
      let (stitch, error) = await InventoryStitch.scan(self, minimumLevel: 0)
      ending = endingReason(stitch, error)
      // Even after locked pieces met on the way, which may only be pieces locked where they
      // were since Mystic Offering opened: the seek clicks nothing, and in the locked part it
      // finds no +0 piece after the levelled ones and ends at the end of the list.
      if strongbox.unlockLocked, stitch.ending == .boundary, strongbox.reachedLevelled, !done,
        interruption == nil
      {
        ending = await walkLocked(after: stitch)
      }
      model.finishScan(nil)
      if interruption != nil {
        ending += " If you changed the offering yourself, check it before offering."
      }
    }
    // The count once a click still in flight has had time to show, against what this run
    // judged Fodder. No input is sent from here on.
    // Detached, so the wait runs out even after a stop cancelled the run.
    await Task.detached { try? await Task.sleep(for: .seconds(2)) }.value
    var tally = strongbox.tally
    tally.total = try? await settledCount(from: -1, within: 2, checked: false)
    let strays = [strongbox.stray, strongbox.heldNote].compactMap { $0 }
    tally.strayTick =
      strays.isEmpty
      ? nil
      : "It may be " + strays.joined(separator: " Or ")
        + " Untick it with its red −, or lock it, before offering."
    var summary = tally.summary(ending: ending)
    if !strongbox.pool.contains(where: { $0.rarity == 5 && $0.level == 20 }) {
      summary =
        "No +20 five-star pieces are saved, so verdicts didn't compare with yours: Scan Inventory first. "
        + summary
    }
    log("end: " + summary)
    saveLog(to: model.strongboxLogFile)
    progress = summary
    model.banner?(
      tally.unjudged == 0
        ? "Ticked \(tally.offered) Fodder" : "Check the offering: not all of it was judged")
  }

  /// Why a walk ended.
  private func endingReason(_ stitch: InventoryStitch, _ error: Error?) -> String {
    let failure: String? =
      if let error, !(error is CancellationError) { error.localizedDescription } else { nil }
    return switch stitch.ending {
    case .boundary: strongbox.endReason ?? "Reached the end of the unlocked +0 pieces."
    case .endOfList: "Reached the end of the list."
    case .lostTrack(let reason): "Stopped: " + reason
    case .belowMinimum, .stopped, nil: interruption ?? failure ?? "Stopped."
    }
  }

  /// Scrolls past the unlocked levelled pieces by their labels, clicking none, to where the
  /// locked pieces start, +0 first, and walks those as it walked the unlocked ones. Returns why
  /// it ended.
  private func walkLocked(after stitch: InventoryStitch) async -> String {
    strongbox.lockedPart = true
    strongbox.reachedLevelled = false
    strongbox.endReason = nil
    progress = "Scrolling past the levelled pieces to the locked ones. Move the mouse to stop."
    log("seek: past the levelled pieces to the locked ones")
    let seek: InventoryStitch.Seek
    do {
      seek = try await InventoryStitch.seekPlusZero(
        self, down: stitch.down, linesPerRow: stitch.linesPerRow)
    } catch {
      let failure = error is CancellationError ? nil : error.localizedDescription
      return interruption ?? failure ?? "Stopped."
    }
    switch seek {
    case .found(let screen, let row, let column):
      log("seek: the locked pieces start at row \(row) column \(column)")
      let (locked, error) = await InventoryStitch.scan(
        self, minimumLevel: 0, resumingAt: screen, row: row, column: column, down: stitch.down,
        linesPerRow: stitch.linesPerRow)
      return endingReason(locked, error)
    case .endOfList:
      return "Reached the end of the list with no locked +0 pieces after the levelled ones."
    case .lostTrack(let reason):
      return "Stopped: " + reason
    }
  }

  /// The first screen: the grid left of the Strongbox's title, the sort bar above it and the
  /// count under it.
  private func firstStrongboxScreen() async -> (FirstScreen, CGRect)? {
    guard let image = await model.capture.nextFrame() else { return nil }
    let (right, header) = await Task.detached {
      (StrongboxReader.gridRight(in: image), StrongboxReader.header(in: image))
    }.value
    guard let right, let header else { return nil }
    // The card pops up beside the grid, level with the tile clicked.
    let card = CardView(
      area: CGRect(x: right, y: 0.03, width: min(0.3, 0.99 - right), height: 0.94))
    guard
      let first = await firstScreen(
        left: right, card: card, header: { _ in header }, footer: StrongboxReader.footer),
      let area = StrongboxReader.countArea(first.labels)
    else { return nil }
    return (first, area)
  }

  // MARK: Tiles

  /// Ticks each tile in turn, keeps the Fodder ticked, locks what's worth keeping and unticks
  /// what can't be judged. Stops at a tile past the unlocked +0 pieces, or once the offering is
  /// full, without taking it.
  func strongboxRead(_ tiles: [InventoryStitch.Tile], _ context: ScanContext) async throws
    -> [InventoryStitch.Card]
  {
    var cards: [InventoryStitch.Card] = []
    var heldAt: Int?
    for tile in tiles {
      let card = try await take(tile, context)
      if let index = heldAt {
        // Another tile's card is up now, or the held tile is unticked unjudged, as before.
        cards[index] = try await lookAgain(context, another: strongbox.cardFresh)
        heldAt = nil
      }
      if strongbox.held != nil { heldAt = cards.count }
      cards.append(card)
      if card == .boundary { break }
    }
    if let index = heldAt { cards[index] = try await lookAgain(context, another: false) }
    cards += Array(repeating: .boundary, count: tiles.count - cards.count)
    let unlocked = strongbox.tally.unlocked.count
    progress =
      "Ticked \(strongbox.tally.offered) Fodder\(unlocked > 0 ? " (\(unlocked) unlocked)" : ""), locked \(strongbox.tally.lockedCount). Move the mouse to stop."
    return cards
  }

  /// Clicks tiles to find the run's place after a scroll, putting back any it ticks: a tile the
  /// run unticked, or one it hasn't reached.
  func strongboxLook(_ tiles: [InventoryStitch.Tile], _ context: ScanContext) async throws
    -> [InventoryStitch.Card]
  {
    try await settleHint()
    var cards: [InventoryStitch.Card] = []
    for tile in tiles {
      guard let before = strongbox.ticked else { throw StrongboxError.count }
      if try await isTicked(tile) {
        // A click on a ticked tile only shows its card.
        try await press(tile.point, context, flag: nil, remember: true)
        guard try await settledCount(from: before, within: 0.6) == before else {
          throw StrongboxError.count
        }
        let card = try await freshCard(label: tile.label)
        log("look: ticked " + describe(card))
        cards.append(card)
        continue
      }
      // Until the count bears out that the click ticked nothing, or the tick is undone.
      try await press(tile.point, context, flag: Self.mayBeTicked, remember: true)
      guard let after = try await settledCount(from: before, within: 2, untilLocked: true) else {
        throw StrongboxError.count
      }
      strongbox.ticked = after
      switch after - before {
      case 1:
        guard try await isTicked(tile) else { throw StrongboxError.noMinus }
        let card = try await freshCard(label: tile.label)
        try await untick(tile, expecting: before, context)
        strongbox.stray = nil
        log("look: ticked a tile, unticked it: " + describe(card))
        cards.append(card)
      case 0:
        let card = try await freshCard(label: tile.label, unchanged: true)
        // A tick that showed only after the wait for the count.
        if try await isTicked(tile) {
          guard try await settledCount(from: before) == before + 1 else {
            throw StrongboxError.count
          }
          strongbox.ticked = before + 1
          try await untick(tile, expecting: before, context)
          log("look: a late tick, unticked it")
        }
        strongbox.stray = nil
        log("look: " + describe(card))
        cards.append(card)
      default: throw StrongboxError.unexpectedCount(expected: before, read: after)
      }
    }
    return cards
  }

  /// One tile not read yet.
  private func take(_ tile: InventoryStitch.Tile, _ context: ScanContext) async throws
    -> InventoryStitch.Card
  {
    guard let before = strongbox.ticked else { throw StrongboxError.count }
    guard before < Strongbox.capacity else {
      strongbox.endReason = "The offering is full."
      return .boundary
    }
    strongbox.cardFresh = false
    // A label above +0 needs no click: the +0 pieces have ended.
    if let label = tile.label, label > 0 {
      reachedLevelled()
      return .boundary
    }
    try await settleHint()
    // A tile with no label may be none: the list has ended.
    if tile.label == nil, try await isVacant(tile) {
      strongbox.endReason = "Reached the end of the list."
      return .boundary
    }
    // Ticked already: by an earlier run stopped short, by hand, or met again in this one.
    let wasTicked = try await isTicked(tile)
    try await press(tile.point, context, flag: Self.mayBeTicked, remember: true)
    guard
      let after = try await settledCount(
        from: before, within: wasTicked ? 0.6 : 2, untilLocked: !wasTicked)
    else {
      throw StrongboxError.count
    }
    strongbox.ticked = after
    if after == before && !wasTicked {
      // Nothing ticked: a locked piece. Read without the tile's level when it may be unlocked:
      // the card's own level and the label must each read +0.
      let (card, image) = try await shownCard(
        label: strongbox.unlockLocked ? nil : tile.label, unchanged: true)
      guard let image, await Self.lockState(of: image) == true else {
        // Left flagged: the tick may yet show.
        throw StrongboxError.noTick
      }
      strongbox.stray = nil
      if strongbox.unlockLocked {
        return try await takeLocked(
          tile, card: fresh(card, image) ? card : .unread, expecting: before, context)
      }
      if let key = card.key, strongboxLocked.contains(key) {
        log("passed over, locked earlier: " + describe(card))
        return card
      }
      // Locked pieces sort to the end only when the screen opens; one locked since stays put.
      strongbox.endReason =
        "Reached a locked piece, taken for the start of the locked ones. If it was locked since Mystic Offering opened, close and reopen Mystic Offering so it moves to the end, then run again."
      log("locked: " + describe(card))
      return .boundary
    }
    guard after == (wasTicked ? before : before + 1) else {
      throw StrongboxError.unexpectedCount(expected: wasTicked ? before : before + 1, read: after)
    }
    // An unlocked piece: past any locked ones met so far.
    if !wasTicked { strongbox.inLocked = false }
    // The tick is on this tile. The card is its own unless the click left the last one up.
    guard try await isTicked(tile) else { throw StrongboxError.noMinus }
    let card = try await freshCard(label: tile.label)
    if strongbox.panelUnchanged, !wasTicked, strongbox.held == nil, after < Strongbox.capacity,
      tile.label == 0
    {
      // As on the first tile, when Mystic Offering opens with its card up. Clicked again once
      // the next tile's card is up, when a click on it, ticked, only shows its card. Not when
      // it fills the offering: no other tile's card could come up. Only a tile labelled +0:
      // the next tile is taken before this one is judged, so judging it mustn't end the row.
      strongbox.held = tile
      strongbox.heldNote =
        if case .read(let artifact) = strongbox.unchangedCard {
          "the \(artifact.setName) \(artifact.slot.label.lowercased()) whose card was up before it was ticked."
        } else {
          "the piece whose card was up before it was ticked."
        }
      strongbox.stray = nil
      log("card: the panel didn't change with the click; looking again after the next tile")
      return .unread
    }
    return try await judge(tile, card, ticked: after, wasTicked: wasTicked, context)
  }

  /// Clicks the tile held back again, ticked, which only shows its card, and judges it as `take`
  /// does: unread still if its card is still the one up. Only once `another` tile's card was
  /// read, another than before its click: a card still on its way in could be taken for the
  /// held tile's. Otherwise it's unticked unjudged, as before it was held.
  private func lookAgain(_ context: ScanContext, another: Bool) async throws
    -> InventoryStitch.Card
  {
    guard let tile = strongbox.held, let before = strongbox.ticked else {
      throw StrongboxError.count
    }
    var card = InventoryStitch.Card.unread
    if another {
      try await settleHint()
      guard try await isTicked(tile) else { throw StrongboxError.noMinus }
      try await press(tile.point, context, flag: nil, remember: true)
      guard try await settledCount(from: before, within: 0.6) == before else {
        throw StrongboxError.count
      }
      card = try await freshCard(label: tile.label)
      log("look again at the tile held back:")
      // Labelled +0 but not on its card: a misread, not the end of the +0 pieces, which the
      // tiles taken since would have passed.
      if let level = card.level, level != 0 {
        log("its card reads +\(level) though its label reads +0, so it's unticked unjudged")
        card = .unread
      }
    } else {
      log("the tile held back: no other card came up, so it's unticked unjudged")
    }
    strongbox.held = nil
    // Named until it's dealt with, should the run stop first.
    let judged = try await judge(tile, card, ticked: before, wasTicked: false, context)
    strongbox.heldNote = nil
    return judged
  }

  /// Keeps a ticked tile's piece as Fodder, locks it, or unticks it, by its card. `ticked` is
  /// the count with it ticked.
  private func judge(
    _ tile: InventoryStitch.Tile, _ card: InventoryStitch.Card, ticked after: Int,
    wasTicked: Bool, _ context: ScanContext
  ) async throws -> InventoryStitch.Card {
    // The count without this piece.
    let without = after - 1
    var verdict: VerdictKind?
    if case .read(let artifact) = card, artifact.rarity == 5, artifact.level == 0 {
      strongbox.stray =
        "the \(artifact.setName) \(artifact.slot.label.lowercased()) whose card the game shows."
      let (pool, roles) = (strongbox.pool, strongbox.roles)
      verdict = await Task.detached(priority: .userInitiated) {
        Self.verdict(for: artifact, pool: pool, roles: roles)
      }.value
    }
    var choice = Strongbox.choice(for: card, verdict: verdict)
    // A tile ticked already, before the run or met again after a scroll placed it wrong, is
    // never credited: crediting it could count a piece twice, and unticking one the run
    // credited would leave the credit behind. Fodder or not judged, it stays ticked and counts
    // as not ticked by this run; a keeper is still locked.
    if wasTicked, choice == .offer || choice == .untick {
      strongbox.stray = nil
      log(
        "tile ticked already, left ticked: " + describe(card) + " verdict "
          + (verdict?.rawValue ?? "-"))
      return card
    }
    if wasTicked, choice == .lock { choice = .lockTicked }
    log(
      "tile label \(tile.label.map { "+\($0)" } ?? "-")\(wasTicked ? " ticked already" : "") card "
        + describe(card) + " verdict " + (verdict?.rawValue ?? "-") + " \(choice)")
    switch choice {
    case .offer:
      strongbox.tally.offered += 1
    case .lock, .lockTicked:
      try await lockShownCard(expecting: without, key: card.key, context)
      strongbox.tally.locked[verdict!, default: 0] += 1
      strongbox.stray = nil
      strongbox.hintWatch = true
      // It may be a piece this run credited, met again: take the credit back, so the count at
      // the end can only err toward a warning.
      if choice == .lockTicked { strongbox.tally.offered = max(0, strongbox.tally.offered - 1) }
    case .untick:
      try await untick(tile, expecting: without, context)
      strongbox.tally.unread += 1
    case .untickAndEnd:
      try await untick(tile, expecting: without, context)
      strongbox.stray = nil
      reachedLevelled()
      return .boundary
    }
    strongbox.stray = nil
    return card
  }

  /// The walk has come to a levelled piece, so the +0 pieces of its part of the list have ended.
  private func reachedLevelled() {
    strongbox.reachedLevelled = true
    strongbox.endReason =
      strongbox.lockedPart || strongbox.inLocked
      ? "Reached the locked levelled pieces." : "Reached the levelled pieces."
  }

  /// A locked piece whose card shows, when Loupe may unlock Fodder: unlocked and ticked when its
  /// verdict is Fodder, otherwise left locked. `card` is unread unless the click brought it up.
  private func takeLocked(
    _ tile: InventoryStitch.Tile, card: InventoryStitch.Card, expecting count: Int,
    _ context: ScanContext
  ) async throws -> InventoryStitch.Card {
    // A piece a run locked since launch may sit among the unlocked ones; any other is taken
    // for the start of the locked ones.
    if !(card.key.map { strongboxLocked.contains($0) } ?? false) { strongbox.inLocked = true }
    var verdict: VerdictKind?
    if case .read(let artifact) = card, artifact.rarity == 5, artifact.level == 0 {
      let (pool, roles) = (strongbox.pool, strongbox.roles)
      verdict = await Task.detached(priority: .userInitiated) {
        Self.verdict(for: artifact, pool: pool, roles: roles)
      }.value
    }
    let choice = Strongbox.lockedChoice(for: card, label: tile.label, verdict: verdict)
    log(
      "locked tile label \(tile.label.map { "+\($0)" } ?? "-") card " + describe(card)
        + " verdict " + (verdict?.rawValue ?? "-") + " \(choice)")
    switch choice {
    case .end:
      reachedLevelled()
      return .boundary
    case .keepLocked:
      strongbox.tally.keptLocked += 1
    case .unlock:
      guard case .read(let artifact) = card else { return card }
      let name = "\(artifact.setName) \(artifact.slot.label.lowercased())"
      try await unlockAndTick(tile, key: card.key, name: name, expecting: count, context)
    }
    return card
  }

  /// Unlocks the locked piece whose card shows, with the card's lock button, then ticks its
  /// tile. Unlocking changes no count, so the button turning tells it took; the tick must then
  /// add one. From the unlock click until the tick shows, the piece is named in the summary as
  /// unlocked and unticked.
  private func unlockAndTick(
    _ tile: InventoryStitch.Tile, key: String?, name: String, expecting count: Int,
    _ context: ScanContext
  ) async throws {
    guard let image = await model.capture.nextFrame(),
      let button = await Task.detached(operation: { StrongboxReader.lockButton(in: image) }).value,
      button.locked == true
    else { throw StrongboxError.noLockButton }
    // Still the card that was judged.
    guard let judged = cardPicture, let now = cardView?.picture(of: image),
      (GrayImage.largestBlockDifference(judged, now, block: 6) ?? 99) < 10
    else { throw StrongboxError.cardChanged }
    try await press(button.center, context)
    strongbox.tally.unlockedUnticked = PendingUnlock(name: name, confirmed: false)
    strongbox.hintWatch = true
    // The card's lock turns, unless a dialog comes up over it.
    var turned = false
    var last: CGImage?
    let deadline = ProcessInfo.processInfo.systemUptime + 1.5
    while ProcessInfo.processInfo.systemUptime < deadline {
      try checkSharing()
      guard let frame = await model.capture.nextFrame() else { continue }
      if StrongboxReader.showsDialog(frame, gridRight: strongbox.gridRight) {
        throw StrongboxError.hint
      }
      last = frame
      if StrongboxReader.lockState(in: frame, at: button.center) == false {
        turned = true
        break
      }
    }
    if !turned {
      // The button may have moved: Vision finds it again.
      guard let last else { throw StrongboxError.unlockDidntTake }
      if await Task.detached(operation: { StrongboxReader.showsHint(last) }).value {
        throw StrongboxError.hint
      }
      guard await Self.lockState(of: last) == false else { throw StrongboxError.unlockDidntTake }
      log("unlock: the button showed unlocked only to Vision")
    }
    strongbox.tally.unlockedUnticked?.confirmed = true
    if let key { strongboxLocked.remove(key) }
    // Unlocking ticks nothing.
    guard let held = try await settledCount(from: count, within: 0.5) else {
      throw StrongboxError.count
    }
    guard held == count else {
      throw StrongboxError.unexpectedCount(expected: count, read: held)
    }
    // A Hint could fade in too faintly for the pixels: Vision looks before the tick.
    try await lookForLateHint(unlock: true)
    try await checkForHint()
    try await press(tile.point, context, flag: Self.mayBeTicked)
    guard let after = try await settledCount(from: count, within: 2) else {
      throw StrongboxError.count
    }
    strongbox.ticked = after
    guard after == count + 1 else {
      throw after == count
        ? StrongboxError.noTick : StrongboxError.unexpectedCount(expected: count + 1, read: after)
    }
    // The count bears the tick out.
    strongbox.tally.unlockedUnticked = nil
    strongbox.tally.offered += 1
    strongbox.tally.unlocked.append(name)
    log("unlocked and ticked: " + name)
    guard try await isTicked(tile) else { throw StrongboxError.noMinus }
    strongbox.stray = nil
  }

  /// The stray tick's message from a click until the count shows what it did.
  static let mayBeTicked = "the piece whose card the game shows."

  /// The offering is full: the walk ends before it scrolls or clicks again.
  var done: Bool { job == .strongbox && (strongbox.ticked ?? 0) >= Strongbox.capacity }
  /// As measured on a 2560 by 1664 window: 9.74 lines a row in Inventory, 9.33 in the
  /// Strongbox. A scroll is measured before the next is aimed by it.
  var linesPerRowSeen: Double { job == .strongbox ? 9.33 : 9.74 }

  nonisolated static func verdict(
    for artifact: Artifact, pool: [Artifact], roles: [CharacterRole]
  ) -> VerdictKind {
    let outcomes = try? RollOutcomes(artifact)
    let matches = CharacterAssessment.evaluate(
      artifact, inventory: pool, roles: roles, outcomes: outcomes)
    return VerdictEngine.evaluate(artifact, matches: matches, inventory: pool, outcomes: outcomes)
      .kind
  }

  // MARK: Actions on the card and tile

  /// Clicks, once a frame from now shows no dialog over the game; when `remember`, keeps how
  /// the card looked then. Flags the piece shown as maybe ticked first when `flag` is given. A
  /// click that throws never pressed, so the flag goes back as it was.
  private func press(
    _ point: CGPoint, _ context: ScanContext, flag: String? = nil, remember: Bool = false
  ) async throws {
    try checkSharing()
    guard let frame = await model.capture.nextFrame() else { throw StrongboxError.count }
    if StrongboxReader.showsDialog(frame, gridRight: strongbox.gridRight) {
      throw StrongboxError.hint
    }
    if remember {
      strongbox.beforeClick = strongbox.cardTop?.picture(of: frame)
      strongbox.clickedAt = nil
    }
    let previous = strongbox.stray
    if let flag { strongbox.stray = flag }
    let gridRight = strongbox.gridRight
    let clear = { (frame: CGImage) throws in
      if StrongboxReader.showsDialog(frame, gridRight: gridRight) { throw StrongboxError.hint }
    }
    do { _ = try await click(point, context, unless: clear) } catch {
      strongbox.stray = previous
      throw error
    }
    // Released by now.
    if remember { strongbox.clickedAt = ProcessInfo.processInfo.systemUptime }
  }

  /// Locks the piece whose card shows, which unticks it. The first lock opens the Hint, and the
  /// lock waits on it: the count holds and the piece stays ticked until you confirm it. So the
  /// piece is remembered from the click on, and a rerun passes over it once you have confirmed.
  /// The memory only matters for a tile that shows locked.
  ///
  /// Once the count bears the lock out, the button and any dialog are told by their pixels, not
  /// Vision: the button stays where it was found, and the Hint covers the gutter `showsDialog`
  /// looks at. Vision has the last word on a button that never shows locked, and looks for a
  /// Hint, which could fade in too faintly for the pixels, before the next input.
  private func lockShownCard(expecting count: Int, key: String?, _ context: ScanContext)
    async throws
  {
    guard let image = await model.capture.nextFrame(),
      let button = await Task.detached(operation: { StrongboxReader.lockButton(in: image) }).value,
      button.locked == false
    else { throw StrongboxError.noLockButton }
    if let key { strongboxLocked.insert(key) }
    try await press(button.center, context)
    let after = try await settledCount(from: count + 1)
    guard after == count else {
      try await checkForHint()
      throw after.map { StrongboxError.unexpectedCount(expected: count, read: $0) }
        ?? StrongboxError.lockDidntTake
    }
    strongbox.ticked = after
    // The card's lock turns, unless the Hint comes up over it.
    let deadline = ProcessInfo.processInfo.systemUptime + 1.5
    var last: CGImage?
    while ProcessInfo.processInfo.systemUptime < deadline {
      try checkSharing()
      guard let frame = await model.capture.nextFrame() else { continue }
      if StrongboxReader.showsDialog(frame, gridRight: strongbox.gridRight) {
        throw StrongboxError.hint
      }
      last = frame
      if StrongboxReader.lockState(in: frame, at: button.center) == true {
        try await lookForLateHint()
        return
      }
    }
    // The button may have moved: Vision finds it again.
    guard let last else { throw StrongboxError.lockDidntTake }
    if await Task.detached(operation: { StrongboxReader.showsHint(last) }).value {
      throw StrongboxError.hint
    }
    guard await Self.lockState(of: last) == true else { throw StrongboxError.lockDidntTake }
    log("lock: the button showed locked only to Vision")
    try await lookForLateHint()
  }

  /// The Hint follows the lock click; look once more after a moment. Only until a lock this run
  /// has gone by without it: the Hint shows until "Don't show again" is ticked, so a lock it
  /// didn't follow means it's off. Vision still looks for it before the next input.
  private func lookForLateHint(unlock: Bool = false) async throws {
    guard !(unlock ? strongbox.unlockHintGone : strongbox.hintGone) else { return }
    await Task.detached { try? await Task.sleep(for: .milliseconds(500)) }.value
    try checkSharing()
    guard let later = await model.capture.nextFrame() else { throw StrongboxError.count }
    if StrongboxReader.showsDialog(later, gridRight: strongbox.gridRight) {
      throw StrongboxError.hint
    }
    try await checkForHint()
    if unlock {
      strongbox.unlockHintGone = true
      log("unlock: no Hint after the first unlock, so none after later ones")
    } else {
      strongbox.hintGone = true
      log("lock: no Hint after the first lock, so none after later ones")
    }
  }

  /// Before any input after a lock: the Hint can show a moment after a lock that took. And
  /// before a scroll, a look for any dialog over the game.
  func settleHint() async throws {
    guard job == .strongbox else { return }
    if strongbox.hintWatch {
      try await checkForHint()
      strongbox.hintWatch = false
    }
    guard let frame = await model.capture.nextFrame() else { throw StrongboxError.count }
    if StrongboxReader.showsDialog(frame, gridRight: strongbox.gridRight) {
      throw StrongboxError.hint
    }
  }

  /// Stops when the game's Hint about locking shows, a dialog in the game's own window that
  /// clicks could land on.
  private func checkForHint() async throws {
    guard let frame = await model.capture.nextFrame() else { throw StrongboxError.count }
    if await Task.detached(operation: { StrongboxReader.showsHint(frame) }).value {
      throw StrongboxError.hint
    }
  }

  /// Unticks a tile with the red − at its top left.
  private func untick(
    _ tile: InventoryStitch.Tile, expecting count: Int, _ context: ScanContext
  ) async throws {
    guard let point = minusPoint(tile), try await isTicked(tile) else {
      throw StrongboxError.noMinus
    }
    try await press(point, context)
    let after = try await settledCount(from: count + 1)
    guard let after, after == count else {
      throw after.map { StrongboxError.unexpectedCount(expected: count, read: $0) }
        ?? StrongboxError.count
    }
    strongbox.ticked = after
  }

  // MARK: Looking

  /// Where a ticked tile's red − is.
  private func minusPoint(_ tile: InventoryStitch.Tile) -> CGPoint? {
    known.map { grid in
      CGPoint(x: tile.point.x - 0.34 * grid.columnPitch, y: tile.point.y - 0.40 * grid.rowPitch)
    }
  }

  /// Whether a tile is vacant, by the pale strip under it, on a frame from now.
  private func isVacant(_ tile: InventoryStitch.Tile) async throws -> Bool {
    try checkSharing()
    guard let grid = known, let image = await model.capture.nextFrame() else {
      throw StrongboxError.count
    }
    // The strip runs through the level label, below the point clicked.
    let y = tile.point.y + 0.35 * grid.rowPitch
    let area = CGRect(
      x: tile.point.x - 0.3 * grid.columnPitch, y: y - 0.009, width: 0.6 * grid.columnPitch,
      height: 0.018)
    guard let share = GridReader.stripShare(in: image, area: area) else { return false }
    if share < 0.2 { log("vacant tile: strip share \(format(share))") }
    return share < 0.2
  }

  /// Whether a tile shows ticked, by its red −, on a frame from now.
  private func isTicked(_ tile: InventoryStitch.Tile) async throws -> Bool {
    try checkSharing()
    guard let point = minusPoint(tile), let image = await model.capture.nextFrame() else {
      throw StrongboxError.count
    }
    return StrongboxReader.isMinus(in: image, at: point)
  }

  nonisolated static func lockState(of image: CGImage) async -> Bool? {
    await Task.detached { StrongboxReader.lockButton(in: image)?.locked }.value
  }

  /// The card the last tile click brought up, or unread when the top of the card panel looks
  /// as it did just before the click: then the click may not have changed it, so it can't be
  /// judged as the tile's own. Text read twice can differ, so it's the picture that tells. A
  /// piece right after an identical copy is left unread too.
  private func freshCard(label: Int?, unchanged: Bool = false) async throws
    -> InventoryStitch.Card
  {
    let (card, image) = try await shownCard(label: label, unchanged: unchanged)
    return fresh(card, image) ? card : .unread
  }

  /// Whether `card`, read from `image`, is one the last tile click brought up: the top of the
  /// card panel looks other than just before the click.
  private func fresh(_ card: InventoryStitch.Card, _ image: CGImage?) -> Bool {
    strongbox.panelUnchanged = false
    strongbox.unchangedCard = nil
    strongbox.cardFresh = false
    guard card.key != nil else { return false }
    guard let image, let before = strongbox.beforeClick,
      let after = strongbox.cardTop?.picture(of: image),
      (GrayImage.largestBlockDifference(before, after, block: 6) ?? 0) > 20
    else {
      strongbox.panelUnchanged = true
      strongbox.unchangedCard = card
      log("card: the panel didn't change with the click, so not judged")
      return false
    }
    strongbox.cardFresh = true
    return true
  }

  /// The card shown once it has held still for a moment, and the frame. Only frames after the
  /// count changed are looked at, so a card that changes a little after the count still counts.
  /// `unchanged` when the click ticked nothing: on a locked tile a toast covers the card for a
  /// moment, so that's waited out. Unread when it never holds still.
  private func shownCard(label: Int?, unchanged: Bool = false) async throws -> (
    InventoryStitch.Card, CGImage?
  ) {
    guard let cardView else { return (.unread, nil) }
    var picture: GrayImage?
    var stillSince = ProcessInfo.processInfo.systemUptime
    // For the log: when the first frame looked at and the last change arrived.
    var firstLook: TimeInterval?
    var lastChange: TimeInterval?
    var settled: CGImage?
    let deadline = ProcessInfo.processInfo.systemUptime + (unchanged ? 4 : 2)
    while ProcessInfo.processInfo.systemUptime < deadline {
      try Task.checkCancellation()
      try checkSharing()
      guard let (image, shown) = await model.capture.nextTimedFrame(timeout: 0.5),
        let next = cardView.picture(of: image)
      else { continue }
      let now = ProcessInfo.processInfo.systemUptime
      let still = picture.map { (GrayImage.largestBlockDifference($0, next, block: 6) ?? 99) < 10 }
      picture = next
      if firstLook == nil { firstLook = shown }
      guard still == true else {
        if still == false { lastChange = shown }
        stillSince = now
        continue
      }
      guard now - stillSince >= 0.35 else { continue }
      if unchanged, await Task.detached(operation: { StrongboxReader.showsToast(image) }).value {
        stillSince = now
        continue
      }
      settled = image
      break
    }
    guard let frame = settled else {
      log("card: never held still")
      return (.unread, nil)
    }
    if let clicked = strongbox.clickedAt {
      let since = { (time: TimeInterval) in String(format: "%.2f", time - clicked) }
      // A change before the first frame looked at, while the count was checked, isn't seen.
      log(
        "card after the release: first looked at " + (firstLook.map { since($0) + "s" } ?? "-")
          + ", last changed " + (lastChange.map { since($0) + "s" } ?? "before that")
          + ", read at " + since(ProcessInfo.processInfo.systemUptime) + "s")
    }
    cardPicture = picture
    let (card, note) = await Task.detached(priority: .userInitiated) {
      Self.read(frame, label: label, cardWidth: StrongboxReader.cardWidth)
    }.value
    if !note.isEmpty { log("card: " + note) }
    return (card, frame)
  }

  /// The offering's count once the latest two frames agree, as soon as it differs from
  /// `before`; what the latest two agree on when it doesn't change within `timeout`. Nil when
  /// they don't agree or can't be read: a newer reading always outweighs an older pair.
  ///
  /// `untilLocked`, after a click on a tile that wasn't ticked: a locked piece can't be ticked,
  /// so once the count agrees it hasn't changed and the clicked tile's own card, another than
  /// before the click and still for 0.3 s, shows locked, it won't change, and the wait ends.
  func settledCount(
    from before: Int, within timeout: Double = 1.5, checked: Bool = true,
    untilLocked: Bool = false
  ) async throws -> Int? {
    guard let area = strongbox.countArea else { return nil }
    var last: Int?
    var agreed: Int?
    var locked = StillnessWatch<GrayImage>(hold: 0.3) {
      (GrayImage.largestBlockDifference($0, $1, block: 6) ?? 99) >= 10
    }
    var asked: GrayImage?
    let deadline = ProcessInfo.processInfo.systemUptime + timeout
    while ProcessInfo.processInfo.systemUptime < deadline {
      if checked {
        try Task.checkCancellation()
        try checkSharing()
      }
      guard let (image, shown) = await model.capture.nextTimedFrame(timeout: 0.5) else { continue }
      let value = await Task.detached { StrongboxReader.count(in: image, area: area) }.value
      let settledCard = untilLocked ? clickedCard(image, at: shown, watch: &locked) : nil
      if let value, value == last {
        agreed = value
        if value != before { return value }
        // Vision looks once per card.
        if let settledCard, !Self.alike(settledCard, asked) {
          asked = settledCard
          if await Self.lockState(of: image) == true {
            log("count: the card shows locked, so nothing will tick")
            return value
          }
        }
      } else {
        agreed = nil
      }
      last = value
    }
    return agreed
  }

  /// The top of the card panel on the frame, once it shows another card than just before the
  /// click and has held still for the watch's hold, by when the frames arrived: the clicked
  /// tile's own card, not the last tile's on its way out or this one on its way in. Nil until
  /// then.
  private func clickedCard(
    _ image: CGImage, at time: TimeInterval, watch: inout StillnessWatch<GrayImage>
  ) -> GrayImage? {
    guard let cardTop = strongbox.cardTop, let before = strongbox.beforeClick,
      let picture = cardTop.picture(of: image),
      (GrayImage.largestBlockDifference(before, picture, block: 6) ?? 0) > 20
    else {
      watch.reset()
      return nil
    }
    return watch.observe(picture, at: time) ? picture : nil
  }

  /// Whether two pictures of the card show the same.
  private static func alike(_ a: GrayImage, _ b: GrayImage?) -> Bool {
    b.map { (GrayImage.largestBlockDifference(a, $0, block: 6) ?? 99) < 10 } ?? false
  }
}

/// Vision and pixel passes over the Mystic Offering screen.
enum StrongboxReader {
  /// How far right of its slot line the card reaches, in multiples of the window's height. Past
  /// it, the panel's own "…through Offerings" shows beside the card, and a long set name
  /// ("Scroll of the Hero of Cinder City:") read as one line with it can't be read.
  static let cardWidth = 0.365

  /// The left edge of the Strongbox's title, "Artifact Strongbox: …", right of the grid; the
  /// grid's text is left of it.
  static func gridRight(in image: CGImage) -> Double? {
    GridReader.recognize(image).filter {
      $0.text.localizedCaseInsensitiveContains("Strongbox:") && $0.bounds.minX > 0.3
    }.map { Double($0.bounds.minX) - 0.015 }.min()
  }

  /// Where the list shows whole tiles, below the sort bar, from the bar's text, which names the
  /// sort. The list fades out above it, and with it a top row's red −, so a row cut there would
  /// read as unticked.
  static func header(in image: CGImage) -> Double? {
    let height = Int(0.16 * Double(image.height))
    let width = Int(0.45 * Double(image.width))
    guard let crop = image.cropping(to: CGRect(x: 0, y: 0, width: width, height: height))
    else { return nil }
    // Below the window's own title, which GeForce NOW draws at the very top, and above the
    // tiles.
    return GridReader.recognize(crop).filter {
      $0.level == nil && (0.045...0.12).contains(Double($0.bounds.midY) * 0.16)
    }.map { Double($0.bounds.maxY) * 0.16 + 0.04 }.max()
  }

  /// The top of the count under the grid, "You can consume the currently selected materials…".
  static func footer(_ labels: [GridLabel]) -> Double? {
    countLines(labels).map { Double($0.bounds.minY) - 0.012 }.min()
  }

  /// Where the count is, with room for its numbers to change width.
  static func countArea(_ labels: [GridLabel]) -> CGRect? {
    let lines = countLines(labels)
    guard lines.count >= 2 else { return nil }
    let union = lines.map(\.bounds).reduce(lines[0].bounds) { $0.union($1) }
    return union.insetBy(dx: -0.02, dy: -0.006).intersection(
      CGRect(x: 0, y: 0, width: 1, height: 1))
  }

  private static func countLines(_ labels: [GridLabel]) -> [GridLabel] {
    // Read from two frames, so each line can appear twice.
    labels.filter {
      $0.text.localizedCaseInsensitiveContains("selected materials")
        || $0.text.localizedCaseInsensitiveContains("Amount required")
    }
  }

  /// Pieces ticked, from the count.
  static func count(in image: CGImage, area: CGRect) -> Int? {
    let rect = CGRect(
      x: area.minX * Double(image.width), y: area.minY * Double(image.height),
      width: area.width * Double(image.width), height: area.height * Double(image.height)
    ).integral
    guard let crop = image.cropping(to: rect) else { return nil }
    let lines = GridReader.recognize(crop).sorted { $0.bounds.minY < $1.bounds.minY }
    return Strongbox.ticked(in: lines.map(\.text).joined(separator: " "))
  }

  /// The card's lock button, on the line of its level tag, near the card's right edge: where
  /// to click it, and whether it shows locked, a salmon lock on slate, or unlocked, a gray lock
  /// on cream. Nil without a card, or when neither shows there.
  static func lockButton(in image: CGImage) -> (center: CGPoint, locked: Bool)? {
    let texts = GridReader.recognize(image)
    let slots = [
      "flower of life", "plume of death", "sands of eon", "goblet of eonothem", "circlet of logos",
    ]
    let anchors = texts.filter { text in
      text.bounds.minX > 0.3 && slots.contains { text.text.lowercased().contains($0) }
    }
    guard anchors.count == 1, let anchor = anchors.first else { return nil }
    // The level tag is the first level-like text under the slot line, at the card's left.
    guard
      let tag = texts.filter({
        $0.level != nil && $0.bounds.minY > anchor.bounds.maxY
          && abs($0.bounds.minX - anchor.bounds.minX) < 0.03
      }).min(by: { $0.bounds.minY < $1.bounds.minY })
    else { return nil }
    // The UI scales with the window's height: the button's middle is 0.267 heights right of the
    // tag's.
    let aspect = Double(image.height) / Double(image.width)
    let center = CGPoint(x: tag.bounds.midX + 0.267 * aspect, y: tag.bounds.midY)
    return lockState(in: image, at: center).map { (center, $0) }
  }

  /// Whether the lock button at `center` shows locked, a salmon lock on slate, or unlocked, a
  /// gray lock on cream. Nil when it shows neither.
  static func lockState(in image: CGImage, at center: CGPoint) -> Bool? {
    let shares = lockShares(in: image, at: center)
    if shares.slate > 0.25, shares.slate + shares.salmon > 0.6 { return true }
    if shares.gray > 0.03, shares.cream > 0.3 { return false }
    return nil
  }

  static func lockShares(in image: CGImage, at center: CGPoint) -> (
    slate: Double, salmon: Double, gray: Double, cream: Double
  ) {
    let aspect = Double(image.height) / Double(image.width)
    let half = 0.012
    let box = CGRect(
      x: center.x - half * aspect, y: center.y - half, width: 2 * half * aspect, height: 2 * half)
    guard let pixels = Pixels(image, area: box) else { return (0, 0, 0, 0) }
    return (
      pixels.share { r, g, b in r < 110 && g < 115 && b < 130 && b > r + 8 },
      pixels.share { r, g, b in r > 150 && r > g + 40 && r > b + 40 },
      pixels.share { r, g, b in (140...205).contains(r) && max(r, g, b) - min(r, g, b) < 14 },
      pixels.share { r, g, b in r > 220 && g > 215 && b > 205 }
    )
  }

  /// Whether the red − of a ticked tile is at `point`.
  static func isMinus(in image: CGImage, at point: CGPoint) -> Bool {
    let box = CGRect(x: point.x - 0.005, y: point.y - 0.007, width: 0.01, height: 0.014)
    guard let pixels = Pixels(image, area: box) else { return false }
    return pixels.share { r, g, b in r > 200 && g < 130 && b < 130 } > 0.3
  }

  /// Whether a dialog covers the middle of the screen, by the dark gutter between the grid and
  /// the card turning the dialog's cream. A pixel test, cheap enough before every click.
  static func showsDialog(_ image: CGImage, gridRight: Double) -> Bool {
    let box = CGRect(x: gridRight - 0.045, y: 0.40, width: 0.02, height: 0.22)
    guard let pixels = Pixels(image, area: box) else { return false }
    return pixels.share { r, g, b in r > 190 && g > 185 && b > 175 } > 0.5
  }

  /// The toast a click on a locked tile brings up over the card for a moment.
  static func showsToast(_ image: CGImage) -> Bool {
    GridReader.recognize(image).contains {
      $0.text.localizedCaseInsensitiveContains("must be unlocked")
    }
  }

  /// The dialog the game shows the first time a piece is locked.
  static func showsHint(_ image: CGImage) -> Bool {
    GridReader.recognize(image).contains {
      $0.text.localizedCaseInsensitiveContains("show again")
        || $0.text.localizedCaseInsensitiveContains("has been locked")
        || $0.text.localizedCaseInsensitiveContains("has been unlocked")
    }
  }
}

/// The RGB pixels of part of a picture.
private struct Pixels {
  let bytes: [UInt8]

  /// `area` in window coordinates from the top left. Nil off the picture.
  init?(_ image: CGImage, area: CGRect) {
    let rect = CGRect(
      x: area.minX * Double(image.width), y: area.minY * Double(image.height),
      width: area.width * Double(image.width), height: area.height * Double(image.height)
    ).integral
    guard rect.minX >= 0, rect.minY >= 0, rect.maxX <= Double(image.width),
      rect.maxY <= Double(image.height), rect.width > 0, rect.height > 0,
      let crop = image.cropping(to: rect)
    else { return nil }
    var bytes = [UInt8](repeating: 0, count: crop.width * crop.height * 4)
    let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
      guard
        let context = CGContext(
          data: buffer.baseAddress, width: crop.width, height: crop.height, bitsPerComponent: 8,
          bytesPerRow: crop.width * 4, space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
      else { return false }
      context.draw(crop, in: CGRect(x: 0, y: 0, width: crop.width, height: crop.height))
      return true
    }
    guard drawn else { return nil }
    self.bytes = bytes
  }

  /// The share of pixels whose red, green and blue pass `test`.
  func share(_ test: (Int, Int, Int) -> Bool) -> Double {
    var count = 0
    for i in stride(from: 0, to: bytes.count, by: 4)
    where test(Int(bytes[i]), Int(bytes[i + 1]), Int(bytes[i + 2])) {
      count += 1
    }
    return Double(count) / Double(max(1, bytes.count / 4))
  }
}
