import LoupeCore
import SwiftUI

enum AccountSummary {
  static func label(_ result: Potential, pool: ComparisonPool, finished: Bool) -> String {
    let scopeLabel =
      switch pool {
      case .allSets, .sameSet: pool.label.lowercased()
      case .twoPiece: pool.label
      }
    guard let chance = result.chanceToBeatBest else { return "No +20 baseline (\(scopeLabel))" }
    let value = finished ? (chance == 1 ? "Yes" : "No") : percent(chance)
    return "Beat saved best: \(value) (\(scopeLabel), n=\(result.comparisonCount))"
  }
}

/// Click-through result surface, except the character rows, which report their frames through
/// `OverlayHitRegions` so the panel can take clicks over them. The interactive strip lives in a
/// separate panel above it.
struct OverlayView: View {
  @ObservedObject var model: Model
  var hitRegions: @MainActor @Sendable ([CGRect]) -> Void = { _ in }

  private var expanded: Bool { model.overlayExpanded }

  var body: some View {
    VStack(alignment: .leading, spacing: expanded ? 10 : 7) {
      statusRow
      if let artifact = model.current {
        if model.assessmentMode == .characters, let verdict = model.verdict {
          VerdictBanner(
            verdict: verdict, compact: true, lines: expanded ? 2 : 1,
            displayedCharacterID: model.selectedMatch?.characterID,
            displayedRoleID: model.selectedMatch?.roleID,
            displayedTier: GradeHeadline(match: model.selectedMatch, artifact: artifact).tier)
        }
        hero(artifact)
        if let breakdown = breakdown(artifact) {
          if expanded {
            StatTable(
              breakdown: breakdown, subject: breakdownSubject,
              mainFits: model.assessmentMode == .characters && model.selectedMatch != nil
                ? true : nil
            )
            .padding(8)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
          } else {
            StatChips(breakdown: breakdown, weighted: breakdownSubject != nil)
          }
        }
        if expanded {
          details(artifact)
        } else {
          accountLine(artifact)
        }
      } else {
        Text(model.status).font(.caption).foregroundStyle(.secondary)
          .lineLimit(expanded ? 5 : 2).fixedSize(horizontal: false, vertical: true)
      }
    }
    .padding(.horizontal, 12).padding(.top, 8).padding(.bottom, 10)
    .frame(maxWidth: .infinity, alignment: .topLeading)
    .background(
      Theme.hud.opacity(0.94),
      in: UnevenRoundedRectangle(
        bottomLeadingRadius: 12, bottomTrailingRadius: 12, style: .continuous)
    )
    .overlay(alignment: .top) { Rectangle().fill(Theme.hairline).frame(height: 1) }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .environment(\.colorScheme, .dark)
    .onPreferenceChange(OverlayHitRegions.self) { regions in
      MainActor.assumeIsolated { hitRegions(regions) }
    }
  }

  private var statusRow: some View {
    HStack(spacing: 6) {
      StatusDot(verified: model.stability.isVerified, active: model.current != nil)
      Text(
        model.current.map { "\($0.slot.label) · \($0.main.label) · +\($0.level)" }
          ?? "Waiting for an Inventory card"
      )
      .font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
      Spacer(minLength: 4)
      if model.current != nil, !model.stability.isVerified {
        Chip(text: "Rechecking", tint: Theme.attention)
      } else if expanded, let artifact = model.current {
        Text(artifact.setName).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
      }
    }
  }

  /// The piece's lines under the shown role's or profile's weights; unweighted when no role
  /// takes the piece, so the reading can still be checked against the card.
  private func breakdown(_ artifact: Artifact) -> StatBreakdown? {
    if model.assessmentMode == .profile { return StatBreakdown(artifact, profile: model.profile) }
    return StatBreakdown(
      artifact, profile: model.selectedMatch?.profile ?? Profile("unweighted", weights: [:]))
  }

  /// Whom the weights are for; nil when nothing weighs the lines.
  private var breakdownSubject: String? {
    model.assessmentMode == .characters ? model.selectedMatch?.characterName : "this profile"
  }

  @ViewBuilder
  private func hero(_ artifact: Artifact) -> some View {
    if model.assessmentMode == .characters {
      let match = model.selectedMatch
      let headline = GradeHeadline(match: match, artifact: artifact)
      HStack(spacing: 10) {
        GradeBadge(tier: headline.tier, size: expanded ? 50 : 40)
        VStack(alignment: .leading, spacing: 2) {
          Text(headline.caption).font(.system(size: 10, weight: .medium))
            .foregroundStyle(headline.kind == .needsReread ? Theme.attention : .secondary)
            .lineLimit(1)
          if let match {
            Text(match.characterName).font(.system(size: expanded ? 15 : 13, weight: .bold))
              .lineLimit(1)
            // A character with several builds always says which one the grade is for.
            if expanded || match.buildName != nil {
              Text(match.roleName).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
          } else {
            Text("Try a manual profile").font(.system(size: 13, weight: .semibold))
          }
        }
        Spacer(minLength: 4)
        if !artifact.isFinished, let chance = match?.grades?.chanceOfAOrBetter {
          VStack(alignment: .trailing, spacing: 0) {
            Text(percent(chance))
              .font(.system(size: expanded ? 17 : 14, weight: .bold, design: .rounded))
              .monospacedDigit().foregroundStyle(Theme.tier(.a))
            Text(expanded ? "finishes A or S" : "A or S").font(.system(size: 9.5))
              .foregroundStyle(.secondary)
          }
        }
      }
    } else {
      HStack(spacing: 10) {
        let result = model.potential
        Text(
          result.map { score(artifact.level == 20 ? $0.currentScore : $0.summary.p50Score) }
            ?? "–"
        )
        .font(.system(size: expanded ? 22 : 18, weight: .bold, design: .rounded)).monospacedDigit()
        .frame(minWidth: expanded ? 50 : 40, minHeight: expanded ? 50 : 40)
        .background(Theme.surfaceStrong, in: RoundedRectangle(cornerRadius: 10))
        VStack(alignment: .leading, spacing: 2) {
          Text(artifact.level == 20 ? "Final score" : "Median +20 score")
            .font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary)
          Text(model.profileName).font(.system(size: 13, weight: .bold)).lineLimit(1)
          if expanded {
            Text(model.profile.explanation).font(.caption).foregroundStyle(.secondary)
              .lineLimit(1)
          }
        }
        Spacer(minLength: 0)
      }
    }
  }

  @ViewBuilder
  private func accountLine(_ artifact: Artifact) -> some View {
    if let result = model.displayedPotential {
      Text(
        AccountSummary.label(result, pool: model.displayedPool, finished: artifact.level == 20)
      )
      .font(.caption2).lineLimit(1).minimumScaleFactor(0.8)
      .foregroundStyle(result.comparisonCount == 0 ? Color.secondary : .primary)
    } else if model.assessmentMode == .characters,
      GradeHeadline(match: model.selectedMatch, artifact: artifact).kind == .needsReread
    {
      Text("Re-read the card; no odds are guessed.").font(.caption2)
        .foregroundStyle(Theme.attention).lineLimit(1)
    } else if let reason = unavailableReason {
      Text(reason).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
        .minimumScaleFactor(0.8)
    }
  }

  private var unavailableReason: String? {
    if model.assessmentMode == .profile { return model.evaluationIssue }
    return model.selectedMatch?.potentialUnavailableReason
  }

  @ViewBuilder
  private func details(_ artifact: Artifact) -> some View {
    let finished = artifact.level == 20
    let grades = model.assessmentMode == .characters ? model.selectedMatch?.grades : nil
    if let result = model.displayedPotential {
      outlook(result, grades: grades, artifact: artifact)
        .padding(8)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
      AccountBlock(result: result, pool: model.displayedPool, finished: finished, compact: true)
        .padding(8)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    } else {
      if let reason = unavailableReason {
        Text(reason).font(.caption).foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      // A finished special-rule piece has a grade but no ordinary forecast.
      if let line = rarityLine(grades, artifact: artifact, compact: true) {
        Text(line).font(.caption2).foregroundStyle(.secondary).lineLimit(2)
      }
    }
    if model.assessmentMode == .characters { users(artifact) }
    Text(
      "Experimental: weighs rolls, not damage. ER needs and crit caps unknown; resin assumes top-level runs."
    )
    .font(.system(size: 9)).foregroundStyle(.tertiary)
    .fixedSize(horizontal: false, vertical: true)
  }

  /// Where the piece lands at +20: on the role's grade bands when it has them, otherwise as
  /// useful-roll scores.
  @ViewBuilder
  private func outlook(
    _ result: Potential, grades: CharacterGradeSummary?, artifact: Artifact
  ) -> some View {
    let finished = artifact.level == 20
    VStack(alignment: .leading, spacing: 5) {
      HStack(alignment: .firstTextBaseline) {
        Text(finished ? "FINAL" : "AT +20").font(.system(size: 8.5, weight: .semibold))
          .foregroundStyle(.secondary)
        Spacer(minLength: 4)
        if !finished {
          Text("\(result.upgradesRemaining) upgrades left").font(.system(size: 9))
            .foregroundStyle(.tertiary)
        }
      }
      if let grades,
        let track = GradeTrack(
          cutoffs: grades.cutoffs, potential: result, finished: finished)
      {
        GradeTrackView(track: track)
      } else if finished {
        Text("Final core score \(score(result.currentScore)) useful-roll points")
          .font(.caption)
      } else {
        OutcomeLadder(result: result, grades: grades, compact: true)
        Text("Now \(score(result.currentScore))").font(.caption).monospacedDigit()
          .foregroundStyle(.secondary)
      }
      if let line = rarityLine(grades, artifact: artifact, compact: true) {
        Text(line).font(.caption2).foregroundStyle(.secondary).lineLimit(2)
          .fixedSize(horizontal: false, vertical: true)
      }
      // The activation and next checkpoint already show in the stat table; warnings don't.
      if !finished, model.recommendation != UpgradeGuidance.checkpoint(artifact) {
        Label(model.recommendation, systemImage: "exclamationmark.circle")
          .font(.caption.weight(.medium)).foregroundStyle(Theme.attention).lineLimit(2)
      }
    }
  }

  private func users(_ artifact: Artifact) -> some View {
    let shortlist = model.characterShortlist
    return VStack(alignment: .leading, spacing: 4) {
      HStack {
        Text("POTENTIAL USERS").font(.system(size: 8.5, weight: .semibold))
          .foregroundStyle(.secondary)
        Spacer()
        Text(RoleRowStatus.orderCaption).font(.system(size: 9)).foregroundStyle(.tertiary)
          .help(RoleRowStatus.orderHelp + CharacterAssessment.coverageDescription)
      }
      if shortlist.allMatches.isEmpty {
        Text(CharacterRoles.noMatchDescription).font(.caption).foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      // The selected character's other builds follow its row, a click away.
      let rows = shortlist.visibleMatches.flatMap { match in
        [(match, false)]
          + (match.id == model.selectedMatch?.id
            ? shortlist.otherBuilds(of: match).map { ($0, true) } : [])
      }
      ForEach(rows, id: \.0.id) { match, nested in
        let selected = model.selectedMatch?.id == match.id
        let headline = GradeHeadline(match: match, artifact: artifact)
        let status = RoleRowStatus(
          match, standing: shortlist.standing(match), artifact: artifact)
        Button {
          model.selectedCharacterID = match.characterID
          model.selectedRoleID = match.roleID
        } label: {
          HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 1).fill(selected ? Theme.accent : .clear)
              .frame(width: 2, height: 12)
              .padding(.leading, nested ? 10 : 0)
            Text(nested ? match.roleName : shortlist.label(match))
              .font(.caption.weight(selected ? .bold : .regular))
              .foregroundStyle(nested ? .secondary : .primary)
              .lineLimit(1)
            Spacer(minLength: 4)
            Text(status.label).font(.system(size: 9.5)).foregroundStyle(.secondary)
            TierChip(tier: headline.tier)
          }
          .opacity(status.setAside && !selected ? 0.45 : 1)
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(status.help ?? "")
        .accessibilityAddTraits(selected ? .isSelected : [])
        .background {
          GeometryReader { proxy in
            Color.clear.preference(
              key: OverlayHitRegions.self, value: [proxy.frame(in: .global)])
          }
        }
      }
      Text("\(rows.count) of \(shortlist.allMatches.count) eligible · the rest in the dashboard")
        .font(.system(size: 9)).foregroundStyle(.secondary)
    }
  }
}
