import Foundation

/// The inventory as a GOOD file, the format Genshin Optimizer and other tools import.
extension Inventory {
  /// Every readable record, unequipped and unlocked, since Loupe doesn't read either. Records
  /// this build can't read are left out. Stat and slot keys are GOOD's already.
  public func exportGOOD() throws -> Data {
    struct File: Encodable {
      let format = "GOOD"
      let version = 2
      let source = "Loupe"
      let artifacts: [Item]
    }
    struct Item: Encodable {
      let setKey: String
      let slotKey: Slot
      let level: Int
      let rarity: Int
      let mainStatKey: Stat
      let location = ""
      let lock = false
      let substats: [Substat]
      let unactivatedSubstats: [Substat]
    }
    let items = artifacts.map { artifact in
      Item(
        setKey: Self.goodSetKey(artifact.setName), slotKey: artifact.slot, level: artifact.level,
        rarity: artifact.rarity, mainStatKey: artifact.main, substats: artifact.substats,
        unactivatedSubstats: artifact.unactivated.map { [$0] } ?? [])
    }
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    return try encoder.encode(File(artifacts: items))
  }

  /// GOOD's key for a set name: each word capitalized, without spaces, punctuation or accents,
  /// so "Gladiator's Finale" is "GladiatorsFinale" and "Ocean-Hued Clam" "OceanHuedClam". A
  /// name that's a key already, as GOOD imports save it, stays as it is.
  public static func goodSetKey(_ name: String) -> String {
    name.folding(options: .diacriticInsensitive, locale: nil)
      .split(whereSeparator: \.isWhitespace)
      .map { word in
        let letters = word.filter(\.isLetter)
        return letters.prefix(1).uppercased() + letters.dropFirst()
      }
      .joined()
  }
}
