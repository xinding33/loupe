import Foundation
import LoupeCore
import Testing

@Test func goodSetKeysFollowGenshinOptimizer() {
  #expect(Inventory.goodSetKey("Gladiator's Finale") == "GladiatorsFinale")
  #expect(Inventory.goodSetKey("Ocean-Hued Clam") == "OceanHuedClam")
  #expect(Inventory.goodSetKey("Echoes of an Offering") == "EchoesOfAnOffering")
  #expect(
    Inventory.goodSetKey("Nighttime Whispers in the Echoing Woods")
      == "NighttimeWhispersInTheEchoingWoods")
  #expect(Inventory.goodSetKey("Maréchaussée Hunter") == "MarechausseeHunter")
  #expect(Inventory.goodSetKey("  Night of the Sky's Unveiling ") == "NightOfTheSkysUnveiling")
  // A known set gets Genshin Optimizer's key whatever the case read, since it reads a key it
  // doesn't know as another set.
  #expect(Inventory.goodSetKey("Gladiator's finaLe") == "GladiatorsFinale")
  #expect(Inventory.goodSetKey("GLADIATORS FINALE") == "GladiatorsFinale")
  // A set it doesn't list yet still gets a key of its shape.
  #expect(Inventory.goodSetKey("A Set From Next Patch") == "ASetFromNextPatch")
  // A GOOD import saves the key itself.
  #expect(Inventory.goodSetKey("SilkenMoonsSerenade") == "SilkenMoonsSerenade")
}

@Test func goodExportReimportsAsTheSamePieces() throws {
  let finished = try Artifact(
    setName: "Gladiator's Finale", slot: .flower, main: .hp, level: 20,
    substats: [
      Substat(.critRate, 11.7), Substat(.critDamage, 23.3), Substat(.atkPercent, 5.8),
      Substat(.energyRecharge, 13.0),
    ])
  let starter = try Artifact(
    setName: "Silken Moon's Serenade", slot: .circlet, main: .critDamage, level: 0,
    substats: [Substat(.atk, 18), Substat(.hpPercent, 4.1), Substat(.energyRecharge, 5.2)],
    unactivated: Substat(.defPercent, 5.1))
  var inventory = Inventory()
  inventory.save(finished)
  inventory.save(starter)

  let data = try inventory.exportGOOD()
  let file = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
  #expect(file["format"] as? String == "GOOD")
  #expect(file["source"] as? String == "Loupe")
  let items = try #require(file["artifacts"] as? [[String: Any]])
  #expect(items.map { $0["setKey"] as? String } == ["GladiatorsFinale", "SilkenMoonsSerenade"])
  #expect(items.allSatisfy { $0["location"] as? String == "" && $0["lock"] as? Bool == false })

  let imported = try Inventory.importGOOD(data)
  #expect(imported.skipped == 0)
  // Set names come back as keys, which match the originals by `setKey`; the cards are the same.
  #expect(imported.artifacts.map(\.cardKey) == [finished.cardKey, starter.cardKey])
}
