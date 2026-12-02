import Foundation
import LoupeCore
import Testing

@testable import Loupe

@MainActor
@Test func settingsOutlastARelaunch() throws {
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  defer { try? FileManager.default.removeItem(at: folder) }
  let inventory = folder.appending(path: "inventory.json")
  let first = Model(inventoryFile: inventory)
  first.setCollectCards(true)
  first.diagnostics.setOptedIn(true)
  first.overlayExpanded = true
  first.assessmentMode = .profile
  first.scope = .sameSet
  first.profileName = "Custom"
  first.customWeights[.energyRecharge] = 40
  first.special = true
  // Quitting turns the reader off, which must not forget the collection choice.
  first.setEnabled(false)

  let second = Model(inventoryFile: inventory)
  #expect(second.scanMode)
  #expect(second.diagnostics.optedIn)
  #expect(second.overlayExpanded)
  #expect(second.assessmentMode == .profile)
  #expect(second.scope == .sameSet)
  #expect(second.profileName == "Custom")
  #expect(second.customWeights[.energyRecharge] == 40)
  #expect(!second.special)
}

@MainActor
@Test func turningTheReaderBackOnRestoresTheCollectionChoice() {
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  defer { try? FileManager.default.removeItem(at: folder) }
  let model = Model(inventoryFile: folder.appending(path: "inventory.json"))
  model.setCollectCards(true)
  model.setEnabled(false)
  #expect(!model.scanMode)
  model.setEnabled(true)
  #expect(model.scanMode)
  model.setCollectCards(false)
  model.setEnabled(false)
  model.setEnabled(true)
  #expect(!model.scanMode)
}

@MainActor
@Test func ownedCharactersOutlastARelaunchAndPlanOnlyOnceAsked() async throws {
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  defer { try? FileManager.default.removeItem(at: folder) }
  let inventory = folder.appending(path: "inventory.json")
  let first = Model(inventoryFile: inventory)
  first.ownedCharacters = [OwnedCharacter(characterID: "furina", building: true)]
  // Nothing is worked out until a farming view asks.
  #expect(await first.settledFarmingPlan() == nil)
  first.requestFarmingPlan()
  let plan = try #require(await first.settledFarmingPlan())
  #expect(plan.domains.map(\.domain.name) == ["Denouement of Sin"])
  #expect(plan.domains.first?.needs.allSatisfy { $0.weight == 2 } == true)

  let second = Model(inventoryFile: inventory)
  #expect(second.ownedCharacters == first.ownedCharacters)
  second.ownedCharacters[0].building = false
  second.requestFarmingPlan()
  #expect(await second.settledFarmingPlan()?.domains.first?.needs.first?.weight == 1)
}

@MainActor
@Test func switchingToAnotherBuildOfTheSameArchetypeReplansAndOutlastsARelaunch() async throws {
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  defer { try? FileManager.default.removeItem(at: folder) }
  let inventory = folder.appending(path: "inventory.json")
  let first = Model(inventoryFile: inventory)
  // Both of Yae Miko's builds are ATK reaction builds; only the role ID tells them apart.
  first.ownedCharacters = [OwnedCharacter(characterID: "yae-miko")]
  #expect(first.ownedCharacters[0].roleID == "yae-miko.stellar-conduct")
  first.requestFarmingPlan()
  let stellar = try #require(await first.settledFarmingPlan())
  #expect(stellar.sets.map(\.set) == ["Disenchantment in Deep Shadow"])

  first.ownedCharacters[0].roleID = "yae-miko.aggravate"
  let aggravate = try #require(await first.settledFarmingPlan())
  #expect(aggravate.sets.map(\.set) == ["Golden Troupe"])
  #expect(aggravate.domains.map(\.domain.name) == ["Denouement of Sin"])

  let second = Model(inventoryFile: inventory)
  #expect(second.ownedCharacters.map(\.roleID) == ["yae-miko.aggravate"])
  second.requestFarmingPlan()
  #expect(await second.settledFarmingPlan()?.sets.map(\.set) == ["Golden Troupe"])
}

@MainActor
@Test func onlyFinishedFiveStarPiecesReplanFarming() async throws {
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  defer { try? FileManager.default.removeItem(at: folder) }
  let model = Model(inventoryFile: folder.appending(path: "inventory.json"))
  model.requestFarmingPlan()
  _ = await model.settledFarmingPlan()
  #expect(model.farmingPlanBuilds == 1)

  // A new drop collected doesn't change what the plan reads.
  model.inventory.save(
    try Artifact(
      setName: "Gilded Dreams", slot: .goblet, main: .elementalMastery, level: 0,
      substats: [Substat(.hpPercent, 5.8), Substat(.critRate, 3.9), Substat(.def, 23)],
      unactivated: Substat(.energyRecharge, 6.5)))
  _ = await model.settledFarmingPlan()
  #expect(model.farmingPlanBuilds == 1)

  model.inventory.save(
    try Artifact(
      setName: "Golden Troupe", slot: .flower, main: .hp, level: 20,
      substats: [
        Substat(.critRate, 23.34), Substat(.critDamage, 7.77), Substat(.atk, 19.45),
        Substat(.def, 23.15),
      ]))
  _ = await model.settledFarmingPlan()
  #expect(model.farmingPlanBuilds == 2)

  model.ownedCharacters = [OwnedCharacter(characterID: "furina")]
  _ = await model.settledFarmingPlan()
  #expect(model.farmingPlanBuilds == 3)
}
