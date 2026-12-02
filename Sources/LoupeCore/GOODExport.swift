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

  /// GOOD's key for a set name. A set Genshin Optimizer knows gets its key whatever the name's
  /// case, since Genshin Optimizer reads a key it doesn't know as another set. Any other is
  /// each word capitalized, without spaces, punctuation or accents, as its keys are: "Ocean-Hued
  /// Clam" is "OceanHuedClam".
  public static func goodSetKey(_ name: String) -> String {
    let folded = name.folding(options: .diacriticInsensitive, locale: nil)
    if let key = knownSetKeys[Artifact.normalizeSet(folded)] { return key }
    return
      folded
      .split(whereSeparator: \.isWhitespace)
      .map { word in
        let letters = word.filter(\.isLetter)
        return letters.prefix(1).uppercased() + letters.dropFirst()
      }
      .joined()
  }

  /// Genshin Optimizer's set keys (`allArtifactSetKeys`, MIT), by `Artifact.normalizeSet`.
  private static let knownSetKeys = Dictionary(
    uniqueKeysWithValues: [
      "ADayCarvedFromRisingWinds", "Adventurer", "ArchaicPetra", "AubadeOfMorningstarAndMoon",
      "Berserker", "BlizzardStrayer", "BloodstainedChivalry", "BraveHeart", "CelestialGift",
      "CrimsonWitchOfFlames", "DeepwoodMemories", "DefendersWill", "DesertPavilionChronicle",
      "DisenchantmentInDeepShadow", "EchoesOfAnOffering", "EmblemOfSeveredFate",
      "FinaleOfTheDeepGalleries", "FlowerOfParadiseLost", "FragmentOfHarmonicWhimsy", "Gambler",
      "GildedDreams", "GladiatorsFinale", "GoldenTroupe", "HeartOfDepth", "HeartOfTheFurnace",
      "HuskOfOpulentDreams", "Instructor", "Lavawalker", "LongNightsOath", "LuckyDog",
      "MaidenBeloved", "MarechausseeHunter", "MartialArtist", "NightOfTheSkysUnveiling",
      "NighttimeWhispersInTheEchoingWoods", "NoblesseOblige", "NymphsDream", "ObsidianCodex",
      "OceanHuedClam", "PaleFlame", "PrayersForDestiny", "PrayersForIllumination",
      "PrayersForWisdom", "PrayersToSpringtime", "ResolutionOfSojourner", "RetracingBolide",
      "ScarletProof", "Scholar", "ScrollOfTheHeroOfCinderCity", "ShimenawasReminiscence",
      "SilkenMoonsSerenade", "SongOfDaysPast", "TenacityOfTheMillelith", "TheExile",
      "ThunderingFury", "Thundersoother", "TinyMiracle", "TravelingDoctor", "UnfinishedReverie",
      "VermillionHereafter", "ViridescentVenerer", "VourukashasGlow", "WanderersTroupe",
    ].map { (Artifact.normalizeSet($0), $0) })
}
