import Foundation
import Testing

@testable import LoupeCore

@Suite struct StatBreakdownTests {
  private func role(character: String) throws -> CharacterRole {
    try #require(CharacterRoles.all.first { $0.characterID == character })
  }

  /// An ATK% goblet at +0: EM, ER and DEF% showing, ATK waiting for +4.
  private func goblet() throws -> Artifact {
    try Artifact(
      setName: "Fragment of Harmonic Whimsy", slot: .goblet, main: .atkPercent, level: 0,
      substats: [
        Substat(.elementalMastery, 19), Substat(.energyRecharge, 5.8),
        Substat(.defPercent, 5.1),
      ],
      unactivated: Substat(.atk, 14))
  }

  @Test func linesKeepCardOrderAndCarryTheRolesWeights() throws {
    let breakdown = StatBreakdown(try goblet(), profile: try role(character: "alyosha").profile)
    #expect(
      breakdown.lines.map(\.stat) == [.elementalMastery, .energyRecharge, .defPercent, .atk])
    #expect(breakdown.lines.map(\.weight) == [0, 100, 0, 25])
    #expect(breakdown.lines.map(\.pips) == [0, 4, 0, 1])
    #expect(breakdown.lines.map(\.relevance) == [.unused, .core, .unused, .utility])
    #expect(breakdown.lines.map(\.rolls) == [1, 1, 1, 1])
    #expect(breakdown.lines.map(\.pending) == [false, false, false, true])
    #expect(breakdown.mainWeight == 100)
  }

  @Test func summaryExplainsWhatTheMainLeavesAndWhatThePieceHas() throws {
    let breakdown = StatBreakdown(try goblet(), profile: try role(character: "alyosha").profile)
    #expect(breakdown.reachable == [.energyRecharge, .atk, .critRate])
    #expect(breakdown.present == [.energyRecharge, .atk])
    #expect(breakdown.missing == [.critRate])
    #expect(
      breakdown.summary(for: "Alyosha")
        == "An ATK% goblet can roll 3 stats Alyosha values: Energy Recharge (core), ATK and "
        + "CRIT Rate (utility). ATK% is the main stat, so it can't also be a substat. It has "
        + "Energy Recharge and ATK, and can't gain CRIT Rate.")
  }

  @Test func summaryCoversEveryAndNoValuedLine() throws {
    let crit = try #require(Profile.presets.first { $0.id == "Crit" })
    let none = try Artifact(
      setName: "Test", slot: .circlet, main: .critRate, level: 0,
      substats: [Substat(.hp, 209), Substat(.def, 16), Substat(.atk, 14)])
    #expect(
      StatBreakdown(none, profile: crit).summary(for: "this profile")
        == "A CRIT Rate circlet can roll 1 stat this profile values: CRIT DMG (core). "
        + "CRIT Rate is the main stat, so it can't also be a substat. It doesn't have it.")
    let flower = try Artifact(
      setName: "Test", slot: .flower, main: .hp, level: 0,
      substats: [Substat(.critRate, 3.9), Substat(.critDamage, 7.8), Substat(.atk, 14)])
    // Three lines and no unactivated one: the fourth is still to come.
    #expect(
      StatBreakdown(flower, profile: crit).summary(for: "this profile")
        == "An HP flower can roll 2 stats this profile values: CRIT Rate and CRIT DMG (core). "
        + "It has all of them.")
    let elemental = try Artifact(
      setName: "Test", slot: .goblet, main: .elementalMastery, level: 0,
      substats: [Substat(.critRate, 3.9), Substat(.hp, 209), Substat(.atk, 14)])
    #expect(
      StatBreakdown(elemental, profile: crit).summary(for: "this profile")
        == "An Elemental Mastery goblet can roll 2 stats this profile values: CRIT Rate and "
        + "CRIT DMG (core). It has CRIT Rate.")
  }

  @Test func damageScalingStatShowsAsThreeQuarterCore() throws {
    let lyney = try #require(CharacterRoles.all.first { $0.roleID == "lyney.atk-crit" })
    let sands = try Artifact(
      setName: "Test", slot: .sands, main: .energyRecharge, level: 0,
      substats: [Substat(.atkPercent, 5.8), Substat(.critRate, 3.9), Substat(.hp, 209)])
    let lines = StatBreakdown(sands, profile: lyney.profile).lines
    #expect(lines.map(\.pips) == [3, 4, 0])
    #expect(lines.map(\.relevance) == [.core, .core, .unused])
  }

  @Test func shortLabelsUseThePlayersAbbreviations() {
    #expect(
      [Stat.elementalMastery, .energyRecharge, .critRate, .critDamage, .atkPercent, .hp].map(
        \.shortLabel) == ["EM", "ER", "CR", "CD", "ATK%", "HP"])
  }
}

@Suite struct GradeTrackTests {
  private let cutoffs: RollGrade.Cutoffs = [
    (.s, 2600), (.a, 1900), (.b, 1300), (.c, 700),
  ]

  @Test func zonesRunFromDToSAndMarkersTakeTheirZonesTier() throws {
    let track = try #require(
      GradeTrack(
        cutoffs: cutoffs, scores: [(.now, 0.9), (.expected, 2.1), (.p90, 3.1), (.best, 5.0)]))
    #expect(track.zones.map(\.tier) == [.d, .c, .b, .a, .s])
    #expect(track.zones.first?.start == 0)
    #expect(track.zones.last?.end == 1)
    for (left, right) in zip(track.zones, track.zones.dropFirst()) {
      #expect(abs(left.end - right.start) < 1e-9)
    }
    #expect(track.markers.map(\.kinds) == [[.now], [.expected], [.p90], [.best]])
    #expect(track.markers.allSatisfy { $0.row != nil })
    #expect(track.markers.map(\.tier) == [.c, .a, .s, .s])
    // The highest outcome sits short of the end, so its label fits.
    #expect(track.markers.last!.position < 1)
  }

  /// Labels shown on one row don't overlap, and none runs off the track.
  private func expectClearLabels(_ track: GradeTrack) {
    for row in [0, 1] {
      let spans = track.markers.filter { $0.row == row }.map { marker in
        let half = GradeTrack.Marker.labelWidth(marker.label) / 2
        return (marker.labelCenter - half, marker.labelCenter + half)
      }
      for span in spans { #expect(span.0 >= 0 && span.1 <= 1) }
      for (left, right) in zip(spans, spans.dropFirst()) { #expect(left.1 <= right.0) }
    }
  }

  @Test func closeMarkersTakeTheOtherRowOrHideTheirLabel() throws {
    let close = try #require(
      GradeTrack(
        cutoffs: cutoffs, scores: [(.now, 1.0), (.expected, 1.12), (.p90, 1.22), (.best, 4.0)]))
    #expect(close.markers.count == 4)
    #expect(close.markers.map(\.row) == [0, 1, nil, 0])
    expectClearLabels(close)
    // Outcomes that tie share one marker and one label.
    let tied = try #require(
      GradeTrack(
        cutoffs: cutoffs, scores: [(.now, 0), (.expected, 0), (.p90, 0), (.best, 0)]))
    #expect(tied.markers.map(\.kinds) == [[.now, .expected, .p90, .best]])
    #expect(tied.markers.first?.label == "now · expected · P90 · best")
    #expect(tied.markers.first?.row == 0)
    #expect(tied.markers.first?.emphasized == true)
    expectClearLabels(tied)
  }

  @Test func trackNeedsCutoffsAndFiniteScores() {
    #expect(GradeTrack(cutoffs: [], scores: [(.final, 2)]) == nil)
    #expect(GradeTrack(cutoffs: cutoffs, scores: [(.final, .nan)]) == nil)
    #expect(GradeTrack(cutoffs: [(.s, .nan), (.a, 1900)], scores: [(.final, 2)]) == nil)
  }

  @Test func gradedMatchesCarryTheirCutoffs() throws {
    let role = try #require(CharacterRoles.all.first { $0.characterID == "alyosha" })
    let goblet = try Artifact(
      setName: "Fragment of Harmonic Whimsy", slot: .goblet, main: .atkPercent, level: 0,
      substats: [
        Substat(.elementalMastery, 19), Substat(.energyRecharge, 5.8),
        Substat(.defPercent, 5.1),
      ],
      unactivated: Substat(.atk, 14))
    let match = try #require(CharacterAssessment.evaluate(goblet, roles: [role]).first)
    let grades = try #require(match.grades)
    let potential = try #require(match.potential)
    #expect(grades.cutoffs.map(\.tier) == [.s, .a, .b, .c])
    let track = try #require(
      GradeTrack(cutoffs: grades.cutoffs, potential: potential, finished: false))
    // The expected score is what the grade reads, so its marker shows the same letter.
    #expect(track.markers.first { $0.kinds.contains(.expected) }?.tier == grades.grade)
  }
}
