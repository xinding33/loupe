import Foundation
import LoupeCore
import Testing

/// What a watch says frame by frame. Pictures are numbers: two differ when more than 1 apart.
private func still(
  _ frames: [(picture: Int, time: Double)], hold: Double = 0.04, resetAfter: Int? = nil
) -> [Bool] {
  var watch = StillnessWatch<Int>(hold: hold) { abs($0 - $1) > 1 }
  var answers: [Bool] = []
  for (index, frame) in frames.enumerated() {
    answers.append(watch.observe(frame.picture, at: frame.time))
    if index == resetAfter { watch.reset() }
  }
  return answers
}

@Test func aPictureIsStillOnlyOnceItHasHeldForTheWholeHold() {
  #expect(still([(5, 0), (5, 0.017), (5, 0.033), (5, 0.05)]) == [false, false, false, true])
}

/// At twenty frames a second one gap is enough, as two frames in a row were before.
@Test func oneGapOfASlowStreamIsEnough() {
  #expect(still([(5, 1), (5, 1.049)]) == [false, true])
}

/// A frame repeated before the picture moves on can't pass for still: the run starts again at
/// the move.
@Test func aRepeatedFrameMidMoveDoesntPassForStill() {
  #expect(
    still([(1, 0), (1, 0.017), (9, 0.033), (9, 0.05), (9, 0.067), (9, 0.083)])
      == [false, false, false, false, false, true])
}

/// Each frame is held against the first of the run, so a picture creeping a little each frame
/// doesn't pass for still.
@Test func aPictureCreepingSlowlyIsntStill() {
  let frames = (0...5).map { (picture: $0, time: Double($0) * 0.017) }
  #expect(!still(frames).contains(true))
}

@Test func resetForgetsTheRun() {
  #expect(still([(5, 0), (5, 0.05), (5, 0.1)], resetAfter: 0) == [false, false, true])
}
