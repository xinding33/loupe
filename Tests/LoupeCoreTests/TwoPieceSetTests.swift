import Foundation
import Testing

@testable import LoupeCore

private func sands(
  _ set: String, _ main: Stat, level: Int = 0, rarity: Int = 5, crit: Double = 3.89
) throws -> Artifact {
  rarity == 4
    ? try Artifact(
      setName: set, slot: .sands, main: main, level: level,
      substats: [Substat(.critRate, 2.18), Substat(.hp, 167.30), Substat(.def, 12.96)],
      rarity: 4)
    : try Artifact(
      setName: set, slot: .sands, main: main, level: level,
      substats: [
        Substat(.critRate, crit), Substat(.critDamage, 7.77), Substat(.hp, 298.75),
        Substat(.def, 23.15),
      ])
}

private func match(_ artifact: Artifact, _ character: String) -> CharacterMatch? {
  CharacterAssessment.evaluate(artifact).first { $0.characterID == character }
}

@Test func twoPieceBonusesNameTheirSets() {
  #expect(SetChoice.two(.atk, .er).name == "2pc ATK% + 2pc ER")
  #expect(SetChoice.two(.atk, .er).requiredPieces == 2)
  #expect(SetChoice.four("Pale Flame").requiredPieces == 4)
  #expect(
    SetChoice.two(.atk, .er).requirement
      == "Needs two pieces each of an ATK% set and an Energy Recharge set.")
  #expect(
    SetChoice.two(.hp, .hp).requirement == "Needs two pieces each of two different HP% sets.")
  #expect(TwoPieceBonus.hp.setKeys == ["tenacityofthemillelith", "vourukashasglow"])
  #expect(TwoPieceBonus.atk.sets.count == 11)
  #expect(ComparisonPool.twoPiece(.atk, .er).label == "ATK% or ER sets")
  #expect(ComparisonPool.twoPiece(.hp, .hp).label == "HP% sets")
}

@Test(arguments: ["Tenacity of the Millelith", "Vourukasha's Glow"])
func anHPSetSandsIsOnSetForNilousTwoPieceHPBuild(set: String) throws {
  let nilou = try #require(match(try sands(set, .hpPercent), "nilou"))
  #expect(nilou.setFit == .preferred)
  #expect(nilou.matchedSet?.name == "2pc HP% + 2pc HP%")
  #expect(nilou.matchedSet?.requiredPieces == 2)
  #expect(nilou.pool == .twoPiece(.hp, .hp))
  #expect(
    nilou.conditions.contains {
      $0.kind == .setActivation
        && $0.explanation.contains("Needs two pieces each of two different HP% sets.")
    })
}

@Test func twoPieceOptionsMatchSetsGrantingEitherBonusInTheirPlace() throws {
  let shenhe = try #require(match(try sands("Gladiator's Finale", .atkPercent), "shenhe"))
  #expect(shenhe.setFit == .alternative)
  #expect(shenhe.matchedSet?.name == "2pc ATK% + 2pc ATK%")
  let charlotte = try #require(
    match(try sands("Emblem of Severed Fate", .energyRecharge), "charlotte"))
  #expect(charlotte.setFit == .alternative)
  #expect(charlotte.matchedSet?.name == "2pc ATK% + 2pc ER")
  #expect(charlotte.pool == .twoPiece(.atk, .er))
  // A set granting neither bonus is an off-piece.
  let offPiece = try #require(match(try sands("Gilded Dreams", .atkPercent), "shenhe"))
  #expect(offPiece.setFit == .offPiece)
  #expect(offPiece.matchedSet == nil)
  #expect(offPiece.pool == .allSets)
}

@Test func theEarlierOptionDecidesWhenAPieceFitsTwo() throws {
  // Kirara lists 2pc HP% + 2pc HP% before four-piece Tenacity of the Millelith.
  let kirara = try #require(match(try sands("Tenacity of the Millelith", .hpPercent), "kirara"))
  #expect(kirara.setFit == .preferred)
  #expect(kirara.matchedSet?.name == "2pc HP% + 2pc HP%")
  // Keqing's Aggravate build lists four-piece Thundering Fury before 2pc ATK% + 2pc Electro.
  let keqing = try Artifact(
    setName: "Thundering Fury", slot: .goblet, main: .electroDamage, level: 0,
    substats: [Substat(.critRate, 3.89), Substat(.critDamage, 7.77), Substat(.hp, 298.75)])
  let aggravate = try #require(
    CharacterAssessment.evaluate(keqing).first { $0.roleID == "keqing.atk-em-crit" })
  #expect(aggravate.setFit == .preferred)
  #expect(aggravate.matchedSet?.name == "Thundering Fury")
  #expect(aggravate.pool == .sameSet)
}

@Test func aFourStarPieceNeverMatchesThroughATwoPieceOption() throws {
  let piece = try sands("Gladiator's Finale", .atkPercent, level: 0, rarity: 4)
  let matches = CharacterAssessment.evaluate(piece)
  #expect(!matches.contains { $0.characterID == "shenhe" })
  #expect(!matches.contains { $0.characterID == "charlotte" })
  // Razor's Physical build names four-piece Gladiator's Finale, which a four-star piece can join.
  #expect(matches.contains { $0.roleID == "razor.atk-crit" })
  #expect(!SetChoice.two(.atk, .atk).matches(piece))
  #expect(SetChoice.four("Gladiator's Finale").matches(piece))
}

@Test func aTwoPieceBuildComparesWithSavedPiecesOfEveryQualifyingSet() throws {
  let piece = try sands("Gladiator's Finale", .atkPercent)
  let inventory = [
    try sands("Shimenawa's Reminiscence", .atkPercent, level: 20, crit: 23.34),
    try sands("Gladiator's Finale", .atkPercent, level: 20, crit: 19.45),
    try sands("Noblesse Oblige", .atkPercent, level: 20, crit: 19.45),
    try sands("Emblem of Severed Fate", .atkPercent, level: 20, crit: 23.34),
  ]
  let matches = CharacterAssessment.evaluate(piece, inventory: inventory)
  let shenhe = try #require(matches.first { $0.characterID == "shenhe" })
  #expect(shenhe.pool == .twoPiece(.atk, .atk))
  // Shimenawa and Gladiator grant ATK%; Noblesse Oblige and Emblem do not.
  #expect(shenhe.potential?.comparisonCount == 2)
  // Charlotte shares Shenhe's stats but her mix takes an ER set, so Emblem competes too: the two
  // pools must not share a forecast.
  let charlotte = try #require(matches.first { $0.characterID == "charlotte" })
  #expect(charlotte.profile.weights == shenhe.profile.weights)
  #expect(charlotte.pool == .twoPiece(.atk, .er))
  #expect(charlotte.potential?.comparisonCount == 3)
  let sameSet = try Potential.evaluate(
    piece, profile: shenhe.profile, inventory: inventory, scope: .sameSet)
  let allSets = try Potential.evaluate(
    piece, profile: shenhe.profile, inventory: inventory, scope: .offPiece)
  #expect(sameSet.comparisonCount == 1)
  #expect(allSets.comparisonCount == 4)
  let role = RoleContext(
    shenhe, artifact: piece, saved: inventory, matches: [shenhe], policy: .standard)
  #expect(role.saved.count == 2)
  #expect(role.kind == "ATK% sands from ATK% sets")
  #expect(role.count(1) == "1 saved ATK% sands from ATK% sets")
}

@Test func rolesShareBackupsWithRolesWearingPiecesFromWithinTheirPool() throws {
  let piece = try sands("Gladiator's Finale", .atkPercent)
  func synthetic(_ id: String, _ sets: [SetChoice]) -> CharacterRole {
    CharacterRole(
      characterID: id, characterName: id.capitalized, roleID: id + ".synthetic",
      roleName: "Synthetic pool test", mains: [.sands: [.atkPercent]],
      usefulStats: [.atkPercent, .critRate, .critDamage], secondaryStats: [],
      sets: sets.map { RoleSet($0, .preferred, "Synthetic set.") }, conditions: [],
      source: RoleSource(
        url: "https://example.invalid/synthetic", section: "Synthetic test only",
        sourceVersion: "test", reviewedOn: "2026-11-28"))
  }
  let roles = [
    synthetic("ada", [.two(.atk, .er)]), synthetic("anna", ["Gladiator's Finale"]),
    synthetic("dorothy", []),
  ]
  let matches = CharacterAssessment.evaluate(piece, roles: roles)
  #expect(matches.map(\.pool) == [.twoPiece(.atk, .er), .sameSet, .allSets])
  let backups = matches.map {
    RoleContext($0, artifact: piece, saved: [], matches: matches, policy: .standard).backups
  }
  // The two-piece role shares with the Gladiator role, the off-piece with everyone.
  #expect(backups == [2, 1, 3])
}
