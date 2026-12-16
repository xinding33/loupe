import Foundation
import Testing

@testable import LoupeCore

// Genshin Optimizer's English set names at commit 7d1fcb7 (MIT), to catch misspelled sets.
private let knownSets: Set<String> = [
  "A Day Carved From Rising Winds", "Adventurer", "Archaic Petra",
  "Aubade of Morningstar and Moon", "Berserker", "Blizzard Strayer", "Bloodstained Chivalry",
  "Brave Heart", "Celestial Gift", "Crimson Witch of Flames", "Deepwood Memories",
  "Defender's Will", "Desert Pavilion Chronicle", "Disenchantment in Deep Shadow",
  "Echoes of an Offering", "Emblem of Severed Fate", "Empyrean Sojourn", "Epochal Advent",
  "Finale of the Deep Galleries",
  "Flower of Paradise Lost", "Fragment of Harmonic Whimsy", "Gambler", "Gilded Dreams",
  "Gladiator's Finale", "Golden Troupe", "Heart of Depth", "Heart of the Furnace",
  "Husk of Opulent Dreams", "Instructor", "Lavawalker", "Long Night's Oath", "Lucky Dog",
  "Maiden Beloved", "Marechaussee Hunter", "Martial Artist", "Night of the Sky's Unveiling",
  "Nighttime Whispers in the Echoing Woods", "Noblesse Oblige", "Nymph's Dream",
  "Obsidian Codex", "Ocean-Hued Clam", "Pale Flame", "Prayers for Destiny",
  "Prayers for Illumination", "Prayers for Wisdom", "Prayers to Springtime",
  "Resolution of Sojourner", "Retracing Bolide", "Scarlet Proof", "Scholar",
  "Scroll of the Hero of Cinder City", "Shimenawa's Reminiscence", "Silken Moon's Serenade",
  "Song of Days Past", "Tenacity of the Millelith", "The Exile", "Thundering Fury",
  "Thundersoother", "Tiny Miracle", "Traveling Doctor", "Unfinished Reverie",
  "Vermillion Hereafter", "Viridescent Venerer", "Vourukasha's Glow", "Wanderer's Troupe",
]

private func flower(_ substats: [Substat], set: String = "Test off-piece") throws -> Artifact {
  try Artifact(setName: set, slot: .flower, main: .hp, level: 20, substats: substats)
}

@Test func archetypesHaveDistinctScoredStatsAndAreAllUsed() {
  #expect(Set(Archetype.all.map { Set($0.usefulStats) }).count == Archetype.all.count)
  #expect(Set(Archetype.all.map(\.id)) == Set(ArchetypeID.allCases))
  let used = Set(Roster.characters.flatMap { $0.builds.map(\.archetype) })
  #expect(used == Set(ArchetypeID.allCases))
}

@Test func rosterIdentitiesAndSetsAreValid() {
  let ids = Roster.characters.map(\.id)
  #expect(Set(ids).count == ids.count)
  #expect(Set(Roster.characters.map(\.name)).count == ids.count)
  #expect(Roster.characters.count >= 120)
  for character in Roster.characters {
    #expect(!character.builds.isEmpty, "\(character.name)")
    #expect(character.builds.count <= 3, "\(character.name)")
    for build in character.builds {
      #expect(!build.sets.isEmpty, "\(character.name)")
      #expect(build.sets.count <= 4, "\(character.name)")
      #expect(Set(build.sets).count == build.sets.count, "\(character.name)")
      // Every build of a character with several is named; a lone build keeps its archetype name.
      #expect((build.name != nil) == (character.builds.count > 1), "\(character.name)")
      for set in build.sets {
        if case .four(let name) = set {
          #expect(knownSets.contains(name), "\(character.name): \(name)")
        }
      }
    }
  }
  for bonus in TwoPieceBonus.allCases {
    for set in bonus.sets { #expect(knownSets.contains(set), "\(bonus): \(set)") }
  }
  let roleIDs = CharacterRoles.all.map(\.roleID)
  #expect(Set(roleIDs).count == roleIDs.count)
}

@Test func everyReviewedRoleKeepsItsPlaceInTheRoster() throws {
  for role in CharacterRoles.reviewed {
    let archetype = try #require(role.archetype, "\(role.roleID)")
    let character = try #require(Roster.characters.first { $0.id == role.characterID })
    #expect(character.builds.contains { $0.archetype == archetype }, "\(role.roleID)")
    #expect(character.name == role.characterName)
    let same = CharacterRoles.all.filter {
      $0.characterID == role.characterID && $0.archetype == archetype
    }
    #expect(same.map(\.roleID) == [role.roleID])
    #expect(same.first?.isReviewed == true)
  }
}

@Test func archetypeRolesUseTheCharactersGobletAndSayTheyAreUnreviewed() throws {
  func roles(_ id: String) -> [CharacterRole] { CharacterRoles.all.filter { $0.characterID == id } }
  let sandrone = try #require(roles("sandrone").first)
  #expect(sandrone.mains[.goblet] == [.atkPercent])
  #expect(sandrone.usefulStats.contains(.elementalMastery))
  #expect(try #require(roles("eula").first).mains[.goblet] == [.physicalDamage])
  #expect(try #require(roles("furina").first).mains[.goblet]?.contains(.hydroDamage) == true)
  let raiden = roles("raiden-shogun")
  #expect(raiden.map(\.roleID) == ["raiden-shogun.hyperbloom", "raiden-shogun.er-crit"])
  let burst = raiden[1]
  #expect(!burst.isReviewed)
  #expect(burst.usefulStats.contains(.energyRecharge))
  #expect(burst.conditions.contains { $0.kind == .coverage })
  #expect(burst.sets.first?.name == "Emblem of Severed Fate")
  #expect(burst.sets.first?.fit == .preferred)
}

@Test func archetypeRolesDoNotChangeReviewedAdvice() throws {
  let pieces = [
    try flower([
      Substat(.elementalMastery, 139.86), Substat(.atk, 19.45), Substat(.def, 23.15),
      Substat(.hpPercent, 5.83),
    ]),
    try flower(
      [
        Substat(.critRate, 10.89), Substat(.critDamage, 21.76), Substat(.hpPercent, 9.91),
        Substat(.atk, 19.45),
      ], set: "Golden Troupe"),
    try Artifact(
      setName: "Emblem of Severed Fate", slot: .sands, main: .energyRecharge, level: 0,
      substats: [Substat(.critRate, 3.89), Substat(.atkPercent, 5.83), Substat(.hp, 298.75)],
      unactivated: Substat(.critDamage, 7.77)),
  ]
  for piece in pieces {
    let reviewed = CharacterAssessment.evaluate(piece, roles: CharacterRoles.reviewed)
    let all = CharacterAssessment.evaluate(piece)
    for match in reviewed {
      let same = try #require(all.first { $0.roleID == match.roleID })
      #expect(same.setFit == match.setFit)
      #expect(same.potential?.currentScore == match.potential?.currentScore)
      #expect(same.potential?.expectedScore == match.potential?.expectedScore)
      #expect(same.grades?.grade == match.grades?.grade)
      #expect(same.grades?.grade == match.grades?.grade)
      #expect(same.conditions.map(\.explanation) == match.conditions.map(\.explanation))
    }
  }
}

@Test func charactersSharingAnArchetypeShareTheForecast() throws {
  let piece = try Artifact(
    setName: "Test off-piece", slot: .goblet, main: .cryoDamage, level: 4,
    substats: [
      Substat(.critRate, 6.61), Substat(.atkPercent, 5.83), Substat(.energyRecharge, 6.48),
      Substat(.critDamage, 7.77),
    ])
  let matches = CharacterAssessment.evaluate(piece).filter { $0.role.archetype == .atkCrit }
  #expect(matches.count > 3)
  let first = try #require(matches.first?.potential)
  for match in matches {
    #expect(match.potential?.expectedScore == first.expectedScore)
    #expect(match.grades?.grade == matches[0].grades?.grade)
  }
}

@Test func healingCircletsFitOnlySupportsWhoHeal() throws {
  let circlet = try Artifact(
    setName: "Noblesse Oblige", slot: .circlet, main: .healing, level: 20,
    substats: [
      Substat(.atkPercent, 29.15), Substat(.energyRecharge, 12.96), Substat(.def, 23.15),
      Substat(.hp, 298.75),
    ])
  let users = Set(CharacterAssessment.evaluate(circlet).map(\.characterID))
  #expect(!users.contains("shenhe"))
  #expect(!users.contains("yun-jin"))
  #expect(users.contains("jean"))
  #expect(users.contains("iansan"))
  #expect(users.contains("kokomi"))
  let shenhe = try #require(CharacterRoles.all.first { $0.characterID == "shenhe" })
  #expect(shenhe.mains[.circlet] == [.atkPercent, .critRate])
}

@Test func dendroTravelerTakesAnEnergySands() throws {
  let sands = try Artifact(
    setName: "Deepwood Memories", slot: .sands, main: .energyRecharge, level: 0,
    substats: [
      Substat(.elementalMastery, 23.31), Substat(.critRate, 3.89), Substat(.critDamage, 7.77),
    ])
  #expect(CharacterAssessment.evaluate(sands).contains { $0.characterID == "traveler-dendro" })
}

private func roles(_ id: String) -> [CharacterRole] {
  CharacterRoles.all.filter { $0.characterID == id }
}

@Test func aBuildsMainStatsReplaceTheArchetypesForThatSlot() throws {
  let wriothesley = try #require(roles("wriothesley").first)
  #expect(wriothesley.archetype == .atkEMCrit)
  #expect(wriothesley.mains[.goblet] == [.atkPercent, .elementalMastery])
  #expect(wriothesley.mains[.sands] == [.atkPercent, .elementalMastery])
  #expect(try #require(roles("albedo").first).mains[.goblet] == [.geoDamage, .defPercent])
  #expect(try #require(roles("mualani").first).mains[.goblet] == [.hydroDamage, .hpPercent])
  let test = RosterCharacter(
    "test", "Test", .hydroDamage,
    [
      Build(.atkSupport, sets: ["Noblesse Oblige"]),
      Build(
        .erCrit, sands: [.energyRecharge], goblets: [.atkPercent], circlet: [.critRate],
        sets: ["Noblesse Oblige"]),
      Build(.hpSupport, circlet: [.hpPercent], sets: ["Noblesse Oblige"]),
    ], heals: true)
  // Without lists, the archetype's rule applies, with a healer's Healing circlet on a support.
  let support = test.role(test.builds[0])
  #expect(support.mains[.sands] == [.atkPercent, .energyRecharge])
  #expect(support.mains[.goblet] == [.atkPercent])
  #expect(support.mains[.circlet] == [.atkPercent, .critRate, .healing])
  // Given lists are complete: the DMG Bonus goblet and the archetype's own extras go.
  let burst = test.role(test.builds[1])
  #expect(burst.mains[.sands] == [.energyRecharge])
  #expect(burst.mains[.goblet] == [.atkPercent])
  #expect(burst.mains[.circlet] == [.critRate])
  #expect(burst.mains[.flower] == [.hp])
  // An explicit circlet is taken as written, even for a healer's support build.
  #expect(test.role(test.builds[2]).mains[.circlet] == [.hpPercent])
  #expect(test.role(test.builds[2]).mains[.goblet] == [.hpPercent])
}

@Test func roleIDsAreUniqueAndKeepTheArchetypeSlugForASingleBuild() throws {
  let ids = CharacterRoles.all.map(\.roleID)
  #expect(Set(ids).count == ids.count)
  #expect(roles("lyney").map(\.roleID) == ["lyney.atk-crit"])
  #expect(roles("lyney").first?.roleName == "ATK crit damage (archetype)")
  #expect(CharacterRoles.all.count == Roster.characters.reduce(0) { $0 + $1.builds.count })
}

@Test func charactersAddedOn20261128HaveTheirArchetypes() {
  #expect(roles("mitya").map(\.archetype) == [.em, .emCrit])
  #expect(roles("valeriy").map(\.archetype) == [.atkSupport])
  #expect(roles("traveler-cryo").map(\.archetype) == [.atkCrit])
  #expect(roles("traveler-cryo").first?.mains[.goblet] == [.atkPercent])
}

@Test func version73CharactersAndSetsAreAssigned() throws {
  // Stellar damage ignores DMG Bonus, so both carry ATK% goblets.
  #expect(roles("anastasya").map(\.archetype) == [.atkEMCrit])
  #expect(roles("anastasya").first?.mains[.sands] == [.atkPercent])
  #expect(roles("anastasya").first?.mains[.goblet] == [.atkPercent])
  #expect(roles("anastasya").first?.sets.first?.name == "Epochal Advent")
  let danica = Dictionary(uniqueKeysWithValues: roles("danica").map { ($0.roleName, $0) })
  #expect(danica["Support"]?.archetype == .atkSupport)
  #expect(danica["Main DPS"]?.archetype == .atkEMCrit)
  #expect(danica["Main DPS"]?.mains[.goblet] == [.atkPercent])
  #expect(OwnedCharacter.defaultRole(for: "danica")?.roleName == "Support")
  #expect(ArtifactDomain.dropping("Epochal Advent")?.name == "Shadow-Tarnished Scars")
  #expect(ArtifactDomain.dropping("Empyrean Sojourn")?.name == "Shadow-Tarnished Scars")
  #expect(TwoPieceBonus.atk.sets.contains("Epochal Advent"))
  #expect(TwoPieceBonus.er.sets.contains("Empyrean Sojourn"))
}

@Test func monaIsABurstSupportAndKleeNoLongerScoresEM() throws {
  let mona = try #require(Roster.characters.first { $0.id == "mona" })
  #expect(mona.builds.map(\.archetype) == [.erSupport])
  #expect(roles("mona").map(\.roleID) == ["mona.er-support"])
  let klee = roles("klee")
  #expect(!klee.isEmpty)
  #expect(klee.allSatisfy { !$0.usefulStats.contains(.elementalMastery) })
  #expect(klee.allSatisfy { $0.mains[.sands]?.contains(.elementalMastery) == false })
}

@Test func aCharacterWithTwoBuildsGetsTwoRolesWithTheirOwnSets() throws {
  let yae = roles("yae-miko")
  #expect(yae.map(\.roleID) == ["yae-miko.aggravate", "yae-miko.stellar-conduct"])
  #expect(yae.map(\.roleName) == ["Aggravate / Lunar-Charged", "Stellar-Conduct"])
  #expect(yae.allSatisfy { $0.buildName == $0.roleName })
  #expect(yae[1].sets.map(\.name) == ["Disenchantment in Deep Shadow", "Heart of the Furnace"])
  let substats = [
    Substat(.critRate, 3.89), Substat(.critDamage, 7.77), Substat(.hp, 298.75),
    Substat(.def, 23.15),
  ]
  let atk = try Artifact(
    setName: "Disenchantment in Deep Shadow", slot: .goblet, main: .atkPercent, level: 0,
    substats: substats)
  let atkMatches = CharacterAssessment.evaluate(atk).filter { $0.characterID == "yae-miko" }
  #expect(atkMatches.map(\.roleID) == ["yae-miko.stellar-conduct"])
  #expect(atkMatches.first?.setFit == .preferred)
  let electro = try Artifact(
    setName: "Golden Troupe", slot: .goblet, main: .electroDamage, level: 0, substats: substats)
  let electroMatches = CharacterAssessment.evaluate(electro).filter {
    $0.characterID == "yae-miko"
  }
  #expect(electroMatches.map(\.roleID) == ["yae-miko.aggravate"])
  #expect(electroMatches.first?.setFit == .preferred)
  // A single-build character has no build name.
  #expect(try #require(roles("lyney").first).buildName == nil)
}

@Test func reviewedRolesReplaceTheirBuildAndTheOtherBuildIsGenerated() throws {
  let raiden = roles("raiden-shogun")
  #expect(raiden.map(\.roleID) == ["raiden-shogun.hyperbloom", "raiden-shogun.er-crit"])
  #expect(raiden.map(\.isReviewed) == [true, false])
  #expect(raiden[0].roleName == "Off-field Hyperbloom trigger")
  #expect(
    raiden[0].sets.map(\.name) == [
      "Flower of Paradise Lost", "Gilded Dreams", "Deepwood Memories",
    ])
  #expect(raiden[1].roleName == "Burst DPS")
  #expect(raiden[1].sets.map(\.name) == ["Emblem of Severed Fate", "Night of the Sky's Unveiling"])
  #expect(raiden.allSatisfy { $0.buildName == $0.roleName })
  let bennett = roles("bennett")
  #expect(bennett.map(\.roleID) == ["bennett.healing-support", "bennett.atk-em-crit"])
  #expect(bennett.map(\.roleName) == ["Healing / ATK support", "Invested support / DPS"])
  #expect(bennett[0].sets.map(\.name).first == "Noblesse Oblige")
  #expect(bennett[0].sets.count == 4)
  for role in CharacterRoles.reviewed {
    let same = try #require(CharacterRoles.all.first { $0.roleID == role.roleID })
    #expect(same.roleName == role.roleName)
    #expect(same.sets.map(\.name) == role.sets.map(\.name))
  }
  // Two reviewed roles take a 2pc + 2pc option beside their four-piece sets.
  for id in ["alhaitham", "kuki-shinobu"] {
    #expect(try #require(roles(id).first).sets.map(\.name).contains("2pc EM + 2pc EM"), "\(id)")
  }
  #expect(CharacterRoles.reviewed.count == 15)
}

@Test func emSupportsTakeCritRateCircletsAndHPCritTakesHPCirclets() throws {
  let citlali = try #require(roles("citlali").first)
  #expect(citlali.mains[.circlet] == [.elementalMastery, .critRate])
  let columbina = try #require(roles("columbina").first)
  #expect(columbina.mains[.circlet] == [.critRate, .critDamage, .hpPercent])
  let circlet = try Artifact(
    setName: "Silken Moon's Serenade", slot: .circlet, main: .critRate, level: 20,
    substats: [
      Substat(.elementalMastery, 116.55), Substat(.energyRecharge, 12.96), Substat(.def, 23.15),
      Substat(.hp, 298.75),
    ])
  #expect(CharacterAssessment.evaluate(circlet).contains { $0.characterID == "citlali" })
}
