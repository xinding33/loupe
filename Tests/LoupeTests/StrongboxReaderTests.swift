import Foundation
import ImageIO
import Testing

@testable import Loupe

/// Snapshots of Mystic Offering, given as colon-separated paths: cards showing locked
/// (`LOUPE_STRONGBOX_LOCKED`), unlocked (`LOUPE_STRONGBOX_UNLOCKED`), and the Hint over the
/// screen (`LOUPE_STRONGBOX_HINT`). Snapshots show the UID, so they stay outside the repository.
private func snapshots(_ key: String) throws -> [CGImage] {
  try (ProcessInfo.processInfo.environment[key] ?? "").split(separator: ":").map { path in
    let url = URL(fileURLWithPath: String(path))
    let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
    return try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
  }
}

private var strongboxSnapshotsGiven: Bool {
  ["LOUPE_STRONGBOX_LOCKED", "LOUPE_STRONGBOX_UNLOCKED", "LOUPE_STRONGBOX_HINT"].allSatisfy {
    ProcessInfo.processInfo.environment[$0] != nil
  }
}

/// After a lock, the button and the Hint are told by their pixels alone: the button where
/// Vision found it shows what Vision makes of it, and the Hint covers the gutter `showsDialog`
/// looks at, wherever the Strongbox's title puts it. A card up is no dialog.
@Test(.enabled(if: strongboxSnapshotsGiven))
func pixelsTellTheLockAndTheHintAsVisionDoes() throws {
  let locked = try snapshots("LOUPE_STRONGBOX_LOCKED")
  let unlocked = try snapshots("LOUPE_STRONGBOX_UNLOCKED")
  let hints = try snapshots("LOUPE_STRONGBOX_HINT")
  var gutters: [Double] = []
  for (image, isLocked) in locked.map({ ($0, true) }) + unlocked.map({ ($0, false) }) {
    let gridRight = try #require(StrongboxReader.gridRight(in: image))
    gutters.append(gridRight)
    let button = try #require(StrongboxReader.lockButton(in: image))
    #expect(button.locked == isLocked)
    #expect(StrongboxReader.lockState(in: image, at: button.center) == isLocked)
    #expect(!StrongboxReader.showsDialog(image, gridRight: gridRight))
    #expect(!StrongboxReader.showsHint(image))
  }
  for hint in hints {
    #expect(StrongboxReader.showsHint(hint))
    for gridRight in gutters + [StrongboxReader.gridRight(in: hint)].compactMap({ $0 }) {
      #expect(StrongboxReader.showsDialog(hint, gridRight: gridRight))
    }
  }
}
