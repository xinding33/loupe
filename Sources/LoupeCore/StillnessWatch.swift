import Foundation

/// Tells when a picture has held still: every frame for at least `hold` seconds alike to the
/// first of them. Time, not a count of frames, because a fast stream repeats a frame when the
/// game drew nothing new in between, and two frames alike then say nothing about a picture still
/// on the move.
public struct StillnessWatch<Picture> {
  public let hold: TimeInterval
  private let differs: (Picture, Picture) -> Bool
  /// The first frame of the still run so far, and when it came.
  private var anchor: (picture: Picture, time: TimeInterval)?

  /// `differs` tells whether a frame moved on from the run's first.
  public init(hold: TimeInterval, differs: @escaping (Picture, Picture) -> Bool) {
    self.hold = hold
    self.differs = differs
  }

  /// Takes the next frame; true once the picture has held still for `hold`. A frame that
  /// differs from the run's first starts a new run.
  public mutating func observe(_ picture: Picture, at time: TimeInterval) -> Bool {
    if let anchor, !differs(anchor.picture, picture) {
      return time - anchor.time >= hold
    }
    anchor = (picture, time)
    return false
  }

  /// Forgets the run, as when the picture is not one to wait on.
  public mutating func reset() {
    anchor = nil
  }
}
