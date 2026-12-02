import Foundation
import LoupeCore
import Testing

/// A +0 sands with a fourth line to come, or at +4 with it come.
private func sands(level: Int = 0, rarity: Int = 5) throws -> Artifact {
  let lines = [Substat(.critRate, 3.9), Substat(.atk, 19), Substat(.def, 23)]
  let fourth = Substat(.hpPercent, 5.8)
  return try Artifact(
    setName: "Gilded Dreams", slot: .sands, main: .elementalMastery, level: level,
    substats: level == 0 ? lines : lines + [fourth], unactivated: level == 0 ? fourth : nil,
    rarity: rarity)
}

@Test func theCountUnderTheGridAddsStrongboxesAndTheRest() {
  let line =
    "You can consume the currently selected materials to create 3 Artifact Strongbox(es) (Amount required to obtain next Strongbox: 1/3)"
  #expect(Strongbox.ticked(in: line) == 10)
  #expect(
    Strongbox.ticked(
      in: line.replacingOccurrences(of: "create 3", with: "create 13")
        .replacingOccurrences(of: "1/3", with: "0/3")) == 39)
  // Vision reads a lone 0 as O, and 1 as l, at times.
  #expect(Strongbox.ticked(in: line.replacingOccurrences(of: "create 3", with: "create O")) == 1)
  #expect(Strongbox.ticked(in: line.replacingOccurrences(of: "1/3", with: "l/3")) == 10)
  #expect(
    Strongbox.ticked(
      in: line.replacingOccurrences(of: "create 3 Artifact", with: "create Artifact")) == nil)
  #expect(Strongbox.ticked(in: line.replacingOccurrences(of: "1/3", with: "/3")) == nil)
  #expect(Strongbox.ticked(in: line.replacingOccurrences(of: "1/3", with: "4/3")) == nil)
}

@Test func onlyAJudgedFiveStarPlusZeroIsOfferedOrLocked() throws {
  let card = InventoryStitch.Card.read(try sands())
  #expect(Strongbox.choice(for: card, verdict: .fodder) == .offer)
  for kind in [VerdictKind.keep, .level, .review] {
    #expect(Strongbox.choice(for: card, verdict: kind) == .lock)
  }
  // Anything in doubt is unticked, never offered.
  #expect(Strongbox.choice(for: card, verdict: nil) == .untick)
  #expect(Strongbox.choice(for: .unread, verdict: .fodder) == .untick)
  #expect(Strongbox.choice(for: .other(key: "x", level: 0), verdict: .fodder) == .untick)
  let fourStar = try Artifact(
    setName: "Instructor", slot: .sands, main: .elementalMastery, level: 0,
    substats: [Substat(.energyRecharge, 4.14), Substat(.critRate, 2.49)], rarity: 4)
  #expect(Strongbox.choice(for: .read(fourStar), verdict: .fodder) == .untick)
  // A levelled piece means the +0 pieces have ended.
  #expect(Strongbox.choice(for: .read(try sands(level: 4)), verdict: .fodder) == .untickAndEnd)
}

@Test func theSummarySaysWhatWasTickedLockedAndLeft() {
  var tally = StrongboxTally()
  tally.offered = 33
  tally.total = 33
  tally.locked = [.level: 4, .review: 2]
  tally.unread = 1
  #expect(
    tally.summary(ending: "The offering is full.")
      == "Ticked 33 Fodder pieces. The offering holds 33: 11 Strongboxes. "
      + "Locked 6: 4 to level, 2 to review. 1 card couldn't be judged, so it's left unticked and "
      + "unlocked. The offering is full.")
  var stray = StrongboxTally()
  stray.offered = 1
  stray.total = 3
  stray.strayTick = "It may be the piece whose card the game shows."
  // Two more ticked than the run judged Fodder: before it started, or a click it couldn't settle.
  #expect(stray.unjudged == 2)
  #expect(
    stray.summary(ending: "Stopped: you used the mouse.")
      == "Ticked 1 Fodder piece. The offering holds 3: 1 Strongbox. Stopped: you used the mouse. "
      + "2 ticked pieces weren't ticked as Fodder by this run: check them before offering. "
      + "It may be the piece whose card the game shows.")
  // A stray click that ticked nothing leaves no warning: the count bears the run out.
  stray.total = 1
  #expect(stray.unjudged == 0)
  #expect(!stray.summary(ending: "Done.").contains("check"))
  stray.total = nil
  #expect(stray.summary(ending: "Done.").hasSuffix("check the offering before offering."))
}
