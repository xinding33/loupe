import AppKit
import Foundation
import SwiftUI
import Testing

@testable import Loupe
@testable import LoupeCore

@MainActor
@Test func shortlistLeadsWithTheVerdictAndKeepsTheEMMainOnlyFit() async throws {
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  let model = Model(inventoryFile: folder.appending(path: "inventory.json"))
  defer { try? FileManager.default.removeItem(at: folder) }
  defer { model.setEnabled(false) }
  model.current = try Artifact(
    setName: "Flower of Paradise Lost", slot: .sands, main: .elementalMastery, level: 0,
    substats: [
      Substat(.hpPercent, 5.83), Substat(.critRate, 3.89), Substat(.def, 23.15),
      Substat(.energyRecharge, 6.48),
    ])
  await model.evaluate()?.value
  // HP%, CRIT Rate and ER on a four-line start grade A for HP reaction damage dealers, which
  // outranks a main-stat-only fit. The EM-only role that wants this set stays in view.
  let selected = try #require(model.selectedMatch)
  #expect(selected.roleID == model.verdict?.roleID)
  #expect(selected.grades?.grade == .a)
  #expect(model.verdict?.title == "Level to +4")
  #expect(model.characterShortlist.visibleMatches.first?.roleID == selected.roleID)
  let fit = try #require(
    model.characterShortlist.visibleMatches.first { $0.usefulStats == [.elementalMastery] })
  #expect(fit.setFit == .preferred)
  #expect(fit.potential == nil)
  #expect(fit.grades == nil)
}

private func shortlistFlower() throws -> Artifact {
  try Artifact(
    setName: "Golden Troupe", slot: .flower, main: .hp, level: 20,
    substats: [
      Substat(.critRate, 23.34), Substat(.critDamage, 7.77), Substat(.atk, 19.45),
      Substat(.def, 23.15),
    ])
}

// Test-only identities exercise expansion without adding unreviewed production roles.
private func syntheticMatch(
  _ id: String, artifact: Artifact, usefulStats: [Stat] = [.critRate],
  setFit: CharacterSetFit = .offPiece, grade: ArtifactTier? = nil, rarityShare: Double = 0.5
) throws -> CharacterMatch {
  let role = CharacterRole(
    characterID: id, characterName: id.capitalized, roleID: id + ".synthetic",
    roleName: "Synthetic shortlist test", mains: [artifact.slot: [artifact.main]],
    usefulStats: usefulStats, secondaryStats: [], sets: [], conditions: [],
    source: RoleSource(
      url: "https://example.invalid/synthetic", section: "Synthetic test only",
      sourceVersion: "test", reviewedOn: "2026-09-27"))
  let potential =
    usefulStats.contains(where: { $0 != artifact.main })
    ? try Potential.evaluate(artifact, profile: role.profile, inventory: [], scope: .offPiece)
    : nil
  let grades = grade.map {
    CharacterGradeSummary(
      grade: $0, chanceOfAOrBetter: nil, rarityShare: rarityShare, p90Share: nil, bestShare: nil,
      replacementDrops: nil, calibrationID: "test", experimental: true)
  }
  return CharacterMatch(
    role: role, setFit: setFit, conditions: [], reasons: [], potential: potential,
    potentialUnavailableReason: potential == nil ? "No eligible core substats" : nil,
    grades: grades)
}

private func expandedMatches(_ artifact: Artifact) throws -> [CharacterMatch] {
  try ["ada", "anna", "dorothy", "evelyn", "grace", "margaret"].map {
    try syntheticMatch($0, artifact: artifact)
  }
}

@MainActor
@Test func shortlistIncludesManualChoiceBeyondFiveAndLeavesProfileUntouched() throws {
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  let model = Model(inventoryFile: folder.appending(path: "inventory.json"))
  defer { try? FileManager.default.removeItem(at: folder) }
  defer { model.setEnabled(false) }
  let artifact = try shortlistFlower()
  model.current = artifact
  model.characterMatches = try expandedMatches(artifact)
  model.potential = try Potential.evaluate(
    artifact, profile: model.profile, inventory: [], scope: .offPiece)
  let manualScore = model.potential?.currentScore
  #expect(model.selectedMatch?.characterID == "ada")
  #expect(!model.characterShortlist.visibleMatches.contains { $0.characterID == "margaret" })

  model.selectedCharacterID = "margaret"
  #expect(model.selectedMatch?.characterID == "margaret")
  #expect(
    model.characterShortlist.visibleMatches.map(\.characterID) == [
      "ada", "anna", "dorothy", "evelyn", "margaret",
    ])
  #expect(model.characterShortlist.allMatches.count == 6)
  #expect(model.profileName == "Crit")
  model.assessmentMode = .profile
  #expect(model.displayedPotential?.currentScore == manualScore)
  model.assessmentMode = .characters
  #expect(model.selectedMatch?.characterID == "margaret")
  #expect(model.displayedPotential?.currentScore == 6)
}

@Test func shortlistDeduplicatesAndOrdersIndependentlyOfInputOrder() throws {
  let artifact = try shortlistFlower()
  let matches = try expandedMatches(artifact)
  let forward = CharacterShortlist(matches: matches, artifact: artifact, selectedCharacterID: nil)
  let reversed = CharacterShortlist(
    matches: Array(matches.reversed()) + matches, artifact: artifact, selectedCharacterID: nil)
  #expect(
    forward.allMatches.map(\.characterID) == [
      "ada", "anna", "dorothy", "evelyn", "grace", "margaret",
    ])
  #expect(reversed.allMatches.map(\.characterID) == forward.allMatches.map(\.characterID))
  #expect(reversed.visibleMatches.map(\.characterID) == forward.visibleMatches.map(\.characterID))
  #expect(Set(reversed.visibleMatches.map(\.characterID)).count == 5)
}

@Test func shortlistRanksByGradeNotRawCrossRoleScore() throws {
  let artifact = try Artifact(
    setName: "Gilded Dreams", slot: .flower, main: .hp, level: 20,
    substats: [
      Substat(.critRate, 3.89), Substat(.defPercent, 36.45), Substat(.hpPercent, 5.83),
      Substat(.atk, 38.90),
    ])
  let matches = CharacterAssessment.evaluate(artifact)
    .filter { ["furina", "itto"].contains($0.characterID) }
  let furina = try #require(matches.first { $0.characterID == "furina" })
  let itto = try #require(matches.first { $0.characterID == "itto" })
  #expect(try #require(furina.potential).currentScore < #require(itto.potential).currentScore)
  let shortlist = CharacterShortlist(matches: matches, artifact: artifact, selectedCharacterID: nil)
  let best = [furina, itto].min {
    ArtifactTier.allCases.firstIndex(of: $0.grades!.grade)!
      < ArtifactTier.allCases.firstIndex(of: $1.grades!.grade)!
  }
  #expect(shortlist.selectedMatch?.characterID == best?.characterID)
}

@Test func shortlistDoesNotPreferCalibratedKukiOverUngradedActiveCritFit() throws {
  let artifact = try shortlistFlower()
  let matches = CharacterAssessment.evaluate(artifact)
  let kuki = try #require(matches.first { $0.characterID == "kuki-shinobu" })
  #expect(kuki.grades?.grade == .d)
  let shortlist = CharacterShortlist(matches: matches, artifact: artifact, selectedCharacterID: nil)
  #expect(shortlist.selectedMatch?.characterID != "kuki-shinobu")
  #expect(shortlist.selectedMatch?.usefulStats.contains(.critRate) == true)
  #expect(shortlist.selectedMatch?.setFit == .preferred)
  let selectedShare = try #require(shortlist.selectedMatch?.grades?.rarityShare)
  #expect(selectedShare < (try #require(kuki.grades?.rarityShare)))
}

@MainActor
@Test func shortlistRetainsSelectionBeyondFiveRealReviewedMatches() async throws {
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  let model = Model(inventoryFile: folder.appending(path: "inventory.json"))
  defer { try? FileManager.default.removeItem(at: folder) }
  defer { model.setEnabled(false) }
  model.current = try shortlistFlower()
  await model.evaluate()?.value
  let all = model.characterShortlist.allMatches
  #expect(all.count > 5)
  let last = try #require(all.last)
  #expect(!model.characterShortlist.visibleMatches.contains { $0.characterID == last.characterID })
  model.selectedCharacterID = last.characterID
  let shortlist = model.characterShortlist
  #expect(model.selectedMatch?.characterID == last.characterID)
  #expect(shortlist.visibleMatches.count == 5)
  #expect(shortlist.visibleMatches.contains { $0.characterID == last.characterID })
  #expect(Set(shortlist.visibleMatches.map(\.characterID)).count == 5)
  #expect(shortlist.allMatches.map(\.characterID) == all.map(\.characterID))
  #expect(
    Set(shortlist.allMatches.map(\.characterID)) == Set(model.characterMatches.map(\.characterID)))
}

@Test func shortlistOrdersOpenRolesThenGradeThenSetThenRarity() throws {
  let artifact = try shortlistFlower()
  let matches = try [
    syntheticMatch("ada", artifact: artifact, grade: .s),
    syntheticMatch("anna", artifact: artifact, setFit: .preferred, grade: .a, rarityShare: 0.2),
    syntheticMatch("dorothy", artifact: artifact, setFit: .preferred, grade: .a, rarityShare: 0.1),
    syntheticMatch("evelyn", artifact: artifact, setFit: .alternative, grade: .a),
    syntheticMatch("grace", artifact: artifact, setFit: .preferred, grade: .b),
    syntheticMatch("margaret", artifact: artifact, usefulStats: [.elementalMastery]),
  ]
  // Saved pieces Ada would wear beat her S, so the verdict sets her aside.
  let shortlist = CharacterShortlist(
    matches: matches, artifact: artifact, selectedCharacterID: nil,
    standings: ["ada.synthetic": .covered(3), "grace.synthetic": .open])
  #expect(
    shortlist.allMatches.map(\.characterID) == [
      "dorothy", "anna", "evelyn", "grace", "margaret", "ada",
    ])
  #expect(shortlist.standing(matches[0]) == .covered(3))
  // Roles missing from the standings are open.
  #expect(shortlist.standing(matches[1]) == .open)
}

@Test func shortlistCoreMainFitSurvivesMoreThanFiveActiveCritUsers() throws {
  let artifact = try Artifact(
    setName: "Golden Troupe", slot: .sands, main: .elementalMastery, level: 20,
    substats: [
      Substat(.critRate, 23.34), Substat(.critDamage, 7.77), Substat(.atk, 19.45),
      Substat(.def, 23.15),
    ])
  let kuki = try #require(
    CharacterAssessment.evaluate(artifact).first { $0.characterID == "kuki-shinobu" })
  let shortlist = CharacterShortlist(
    matches: try expandedMatches(artifact) + [kuki], artifact: artifact, selectedCharacterID: nil)
  #expect(shortlist.allMatches.count == 7)
  #expect(shortlist.visibleMatches.count == 5)
  #expect(shortlist.selectedMatch?.characterID == "kuki-shinobu")
  #expect(shortlist.selectedMatch?.potential == nil)
  #expect(shortlist.selectedMatch?.grades == nil)
}

@Test(arguments: [Slot.flower, .plume])
func shortlistFixedMainDoesNotCountAsCoreFit(slot: Slot) throws {
  let artifact = try Artifact(
    setName: "Golden Troupe", slot: slot, main: slot == .flower ? .hp : .atk, level: 0,
    substats: [Substat(.critRate, 3.89), Substat(.hpPercent, 5.83), Substat(.def, 23.15)],
    unactivated: Substat(.elementalMastery, 23.31))
  let fixedMain = try syntheticMatch(
    "ada", artifact: artifact, usefulStats: [artifact.main], setFit: .preferred)
  let graded = try syntheticMatch("grace", artifact: artifact, grade: .d)
  let shortlist = CharacterShortlist(
    matches: [fixedMain, graded], artifact: artifact, selectedCharacterID: nil)
  #expect(shortlist.allMatches.map(\.characterID) == ["grace", "ada"])
}

@Test func shortlistEmptyAndUnavailableSelectionDoNotInventCandidates() throws {
  let artifact = try shortlistFlower()
  let empty = CharacterShortlist(matches: [], artifact: artifact, selectedCharacterID: "ada")
  #expect(empty.selectedMatch == nil)
  #expect(empty.visibleMatches.isEmpty)
  let matches = try expandedMatches(artifact)
  let missing = CharacterShortlist(
    matches: matches, artifact: artifact, selectedCharacterID: "missing")
  #expect(missing.selectedMatch?.characterID == "ada")
  let noArtifact = CharacterShortlist(matches: matches, artifact: nil, selectedCharacterID: "ada")
  #expect(noArtifact.selectedMatch == nil)
  #expect(noArtifact.allMatches.isEmpty)
  #expect(noArtifact.visibleMatches.isEmpty)
}

@MainActor
@Test func shortlistClearsDuringEvaluationAndRejectsStaleResults() async throws {
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  let model = Model(inventoryFile: folder.appending(path: "inventory.json"))
  defer { try? FileManager.default.removeItem(at: folder) }
  defer { model.setEnabled(false) }
  model.current = try shortlistFlower()
  await model.evaluate()?.value
  model.selectedCharacterID = "furina"
  #expect(model.selectedMatch?.characterID == "furina")
  let stale = model.evaluate()
  #expect(model.characterShortlist.visibleMatches.isEmpty)
  #expect(model.selectedMatch == nil)
  let next = try Artifact(
    setName: "Husk of Opulent Dreams", slot: .goblet, main: .geoDamage, level: 0,
    substats: [
      Substat(.critRate, 3.89), Substat(.defPercent, 7.29), Substat(.def, 23.15),
      Substat(.energyRecharge, 6.48),
    ])
  model.current = next
  let fresh = model.evaluate()
  await stale?.value
  await fresh?.value
  #expect(model.current?.signature == next.signature)
  #expect(model.selectedMatch?.characterID == "albedo")
  #expect(!model.characterShortlist.allMatches.contains { $0.characterID == "furina" })
  let pending = model.evaluate()
  model.setEnabled(false)
  await pending?.value
  #expect(model.current == nil)
  #expect(model.characterShortlist.visibleMatches.isEmpty)
  #expect(model.selectedMatch == nil)
  #expect(model.displayedPotential == nil)
}

@MainActor
@Test func shortlistRendersExpandedCoverageWhenRequested() throws {
  guard let output = ProcessInfo.processInfo.environment["LOUPE_UI_PROOF"] else { return }
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  let model = Model(inventoryFile: folder.appending(path: "inventory.json"))
  defer { try? FileManager.default.removeItem(at: folder) }
  defer { model.setEnabled(false) }
  let artifact = try shortlistFlower()
  model.current = artifact
  model.characterMatches = CharacterAssessment.evaluate(artifact)
  #expect(model.characterShortlist.allMatches.count > 5)
  let selected = try #require(model.characterShortlist.allMatches.last)
  model.selectedCharacterID = selected.characterID
  model.overlayExpanded = true
  #expect(
    model.characterShortlist.visibleMatches.contains { $0.characterID == selected.characterID })
  try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
  let overlay = ImageRenderer(content: OverlayView(model: model).frame(width: 360, height: 602))
  overlay.scale = 2
  let image = try #require(overlay.cgImage)
  let data = try #require(
    NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))
  try data.write(
    to: URL(fileURLWithPath: output).appending(path: "shortlist-expanded.png"),
    options: .withoutOverwriting)

  let host = NSHostingView(
    rootView: CharacterAssessmentView(model: model, artifact: artifact)
      .padding(16).frame(width: 850, height: 400, alignment: .topLeading)
      .background(Theme.hud).environment(\.colorScheme, .dark))
  let window = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 850, height: 400), styleMask: [.borderless],
    backing: .buffered, defer: false)
  window.appearance = NSAppearance(named: .darkAqua)
  window.contentView = host
  host.frame = window.contentLayoutRect
  host.layoutSubtreeIfNeeded()
  let bitmap = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
  host.cacheDisplay(in: host.bounds, to: bitmap)
  let dashboardData = try #require(bitmap.representation(using: .png, properties: [:]))
  try dashboardData.write(
    to: URL(fileURLWithPath: output).appending(path: "shortlist-dashboard.png"),
    options: .withoutOverwriting)
}

@Test func verdictCharacterLeadsUnlessTheUserChoseAnother() throws {
  let artifact = try shortlistFlower()
  let matches = try expandedMatches(artifact)
  let plain = CharacterShortlist(matches: matches, artifact: artifact, selectedCharacterID: nil)
  let led = CharacterShortlist(
    matches: matches, artifact: artifact, selectedCharacterID: nil, leadingCharacterID: "margaret")
  #expect(led.allMatches.first?.characterID == "margaret")
  #expect(led.selectedMatch?.characterID == "margaret")
  #expect(led.visibleMatches.first?.characterID == "margaret")
  // The rest keep their browsing order.
  #expect(
    led.allMatches.dropFirst().map(\.characterID)
      == plain.allMatches.map(\.characterID).filter { $0 != "margaret" })
  let manual = CharacterShortlist(
    matches: matches, artifact: artifact, selectedCharacterID: "ada",
    leadingCharacterID: "margaret")
  #expect(manual.selectedMatch?.characterID == "ada")
  let unknown = CharacterShortlist(
    matches: matches, artifact: artifact, selectedCharacterID: nil, leadingCharacterID: "nobody")
  #expect(unknown.allMatches.map(\.characterID) == plain.allMatches.map(\.characterID))
}

@Test func shortlistShowsDifferentArchetypesBeforeRepeatingOne() throws {
  let artifact = try Artifact(
    setName: "Golden Troupe", slot: .flower, main: .hp, level: 20,
    substats: [
      Substat(.critRate, 10.89), Substat(.critDamage, 21.76), Substat(.hpPercent, 9.91),
      Substat(.elementalMastery, 23.31),
    ])
  let matches = CharacterAssessment.evaluate(artifact)
  let shortlist = CharacterShortlist(matches: matches, artifact: artifact, selectedCharacterID: nil)
  let visible = shortlist.visibleMatches
  #expect(visible.count == 5)
  #expect(Set(visible.map(\.role.archetype)).count == 5)
  // Preferred-set roles still lead, and the reviewed role leads its archetype.
  #expect(visible.first?.setFit == .preferred)
  #expect(visible.contains { $0.characterID == "furina" })
}

@MainActor
@Test func shortlistLeadsWithTheVerdictsRoleAndKeepsOtherRoles() async throws {
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  let model = Model(inventoryFile: folder.appending(path: "inventory.json"))
  defer { try? FileManager.default.removeItem(at: folder) }
  defer { model.setEnabled(false) }
  // An EM-heavy Obsidian Codex flower: Ifa's EM role keeps it, her ATK crit role grades it low.
  model.current = try Artifact(
    setName: "Obsidian Codex", slot: .flower, main: .hp, level: 20,
    substats: [
      Substat(.elementalMastery, 139.86), Substat(.critRate, 3.89), Substat(.critDamage, 7.77),
      Substat(.atk, 19.45),
    ])
  await model.evaluate()?.value
  let verdict = try #require(model.verdict)
  let shortlist = model.characterShortlist
  #expect(shortlist.selectedMatch?.roleID == verdict.roleID)
  #expect(shortlist.visibleMatches.first?.roleID == verdict.roleID)
  let ifa = shortlist.allMatches.filter { $0.characterID == "ifa" }.map(\.roleID)
  #expect(Set(ifa) == ["ifa.em", "ifa.atk-crit"])
  #expect(
    shortlist.label(try #require(shortlist.allMatches.first { $0.roleID == "ifa.em" })) != "Ifa")
  model.selectedCharacterID = "ifa"
  model.selectedRoleID = "ifa.atk-crit"
  #expect(model.selectedMatch?.roleID == "ifa.atk-crit")
  #expect(model.characterShortlist.visibleMatches.contains { $0.roleID == "ifa.atk-crit" })
}

@MainActor
@Test func shortlistShowsOpenRolesBeforeSetAsideOnes() async throws {
  let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
  let model = Model(inventoryFile: folder.appending(path: "inventory.json"))
  defer { try? FileManager.default.removeItem(at: folder) }
  defer { model.setEnabled(false) }
  func flower(_ set: String, _ lines: [(Stat, Double)]) throws -> Artifact {
    try Artifact(
      setName: set, slot: .flower, main: .hp, level: 20,
      substats: lines.map { Substat($0.0, $0.1) })
  }
  // The user's report: one stronger saved Codex flower and crit flowers of other sets.
  var inventory = Inventory()
  for piece in try [
    flower(
      "Golden Troupe",
      [(.critDamage, 26.4), (.critRate, 7.4), (.energyRecharge, 5.8), (.atkPercent, 4.1)]),
    flower(
      "Heart of the Furnace",
      [(.atk, 19), (.critRate, 8.9), (.atkPercent, 11.1), (.critDamage, 21)]),
    flower(
      "Obsidian Codex",
      [(.critRate, 6.6), (.critDamage, 23.3), (.defPercent, 6.6), (.atkPercent, 5.3)]),
  ] {
    inventory.save(piece)
  }
  model.inventory = inventory
  model.current = try flower(
    "Obsidian Codex",
    [(.critRate, 7.8), (.critDamage, 5.4), (.atkPercent, 9.9), (.defPercent, 17.5)])
  await model.evaluate()?.value
  let shortlist = model.characterShortlist
  #expect(model.verdict?.kind == .keep)
  #expect(shortlist.selectedMatch?.roleID == model.verdict?.roleID)
  // Set-aside roles of new archetypes, such as off-set Gorou, do not hide open ones.
  let standings = shortlist.visibleMatches.map { shortlist.standing($0) == .open }
  #expect(standings == standings.sorted { $0 && !$1 })
  #expect(standings.filter { $0 }.count >= 3)
  let gorou = try #require(shortlist.allMatches.first { $0.characterID == "gorou" })
  #expect(shortlist.standing(gorou) == .offSetBelowBar(.s))
  #expect(
    RoleRowStatus(gorou, standing: shortlist.standing(gorou), artifact: model.current!).setAside)
}

private func raidenFlower(emHeavy: Bool) throws -> Artifact {
  try Artifact(
    setName: emHeavy ? "Flower of Paradise Lost" : "Emblem of Severed Fate", slot: .flower,
    main: .hp, level: 20,
    substats: emHeavy
      ? [
        Substat(.elementalMastery, 139.86), Substat(.atk, 19.45), Substat(.def, 23.15),
        Substat(.hpPercent, 5.83),
      ]
      : [
        Substat(.critRate, 11.67), Substat(.critDamage, 15.54), Substat(.energyRecharge, 12.96),
        Substat(.def, 23.15),
      ])
}

@Test(arguments: [true, false])
func shortlistShowsOneRowPerCharacterWithItsBestRatedBuild(emHeavy: Bool) throws {
  let artifact = try raidenFlower(emHeavy: emHeavy)
  let matches = CharacterAssessment.evaluate(artifact)
  let raiden = matches.filter { $0.characterID == "raiden-shogun" }
  #expect(Set(raiden.map(\.roleID)) == ["raiden-shogun.hyperbloom", "raiden-shogun.er-crit"])
  let best = emHeavy ? "raiden-shogun.hyperbloom" : "raiden-shogun.er-crit"
  let other = try #require(raiden.first { $0.roleID != best })
  let leader = try #require(raiden.first { $0.roleID == best })
  func rank(_ match: CharacterMatch) -> Int {
    match.grades.flatMap { ArtifactTier.allCases.firstIndex(of: $0.grade) } ?? .max
  }
  #expect(rank(leader) < rank(other))
  let shortlist = CharacterShortlist(
    matches: raiden + matches.filter { $0.characterID == "lyney" }, artifact: artifact,
    selectedCharacterID: nil)
  #expect(shortlist.visibleMatches.filter { $0.characterID == "raiden-shogun" }.count == 1)
  #expect(shortlist.visibleMatches.first?.roleID == best)
  #expect(shortlist.otherBuilds(of: leader).map(\.roleID) == [other.roleID])
}

@Test func shortlistLabelsNameTheBuildOfEveryMultiBuildCharacter() throws {
  let artifact = try raidenFlower(emHeavy: false)
  let matches = CharacterAssessment.evaluate(artifact)
  let burst = try #require(matches.first { $0.roleID == "raiden-shogun.er-crit" })
  let lyney = try #require(matches.first { $0.characterID == "lyney" })
  // Raiden's other build is not in this list, but she has two in the dataset.
  let shortlist = CharacterShortlist(
    matches: [burst, lyney], artifact: artifact, selectedCharacterID: nil)
  #expect(shortlist.label(burst) == "Raiden Shogun · Burst DPS")
  #expect(shortlist.label(lyney) == "Lyney")
  let all = CharacterShortlist(matches: matches, artifact: artifact, selectedCharacterID: nil)
  let hyperbloom = try #require(all.allMatches.first { $0.roleID == "raiden-shogun.hyperbloom" })
  #expect(all.label(hyperbloom) == "Raiden Shogun · Off-field Hyperbloom trigger")
}

@Test func verdictTextNamesTheBuildOfAMultiBuildCharacter() throws {
  let artifact = try raidenFlower(emHeavy: false)
  let matches = CharacterAssessment.evaluate(artifact)
  let raiden = VerdictEngine.evaluate(
    artifact, matches: matches.filter { $0.characterID == "raiden-shogun" }, inventory: [])
  #expect(raiden.roleID == "raiden-shogun.er-crit")
  #expect(raiden.buildName == "Burst DPS")
  #expect(raiden.subject == "Raiden Shogun, Burst DPS")
  #expect(raiden.summary == "Raiden Shogun, Burst DPS · \(raiden.reason)")
  #expect(
    VerdictBanner.text(raiden, lines: 1, displayedCharacterID: "lyney")
      == "Raiden Shogun, Burst DPS · \(raiden.reason)")
  let lyney = VerdictEngine.evaluate(
    artifact, matches: matches.filter { $0.characterID == "lyney" }, inventory: [])
  #expect(lyney.buildName == nil)
  #expect(lyney.summary == "Lyney · \(lyney.reason)")
}

@Test func twoPieceMatchesLabelTheirBonuses() throws {
  let sands = try Artifact(
    setName: "Emblem of Severed Fate", slot: .sands, main: .energyRecharge, level: 0,
    substats: [
      Substat(.atkPercent, 5.83), Substat(.critRate, 3.89), Substat(.hp, 298.75),
      Substat(.def, 23.15),
    ])
  let charlotte = try #require(
    CharacterAssessment.evaluate(sands).first { $0.characterID == "charlotte" })
  #expect(charlotte.setLabel == "Alt 2pc ATK% + 2pc ER")
  #expect(charlotte.setDescription == "Alternative 2pc ATK% + 2pc ER candidate")
  let status = RoleRowStatus(charlotte, standing: .covered(2), artifact: sands)
  #expect(
    status.help
      == "2 saved Energy Recharge sands from ATK% or Energy Recharge sets already cover this role.")
  let lyney = try #require(CharacterAssessment.evaluate(sands).first { $0.characterID == "lyney" })
  #expect(lyney.setLabel == "Off-piece")
  #expect(
    RoleRowStatus(lyney, standing: .covered(1), artifact: sands).help
      == "1 saved Energy Recharge sands already covers this role.")
}
