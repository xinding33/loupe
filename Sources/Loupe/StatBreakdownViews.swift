import LoupeCore
import SwiftUI

extension StatRelevance {
  var color: Color {
    switch self {
    case .core: Theme.accent
    case .utility: .primary
    case .unused: .secondary
    }
  }
}

/// Four bars for a stat's roll weight in quarters.
struct WeightPips: View {
  let filled: Int
  var tint: Color = Theme.accent

  var body: some View {
    HStack(spacing: 2) {
      ForEach(0..<4, id: \.self) { index in
        RoundedRectangle(cornerRadius: 1.5, style: .continuous)
          .fill(index < filled ? tint : Theme.surfaceStrong)
          .frame(width: 8, height: 5)
      }
    }
    .accessibilityElement()
    .accessibilityLabel("\(filled) of 4")
  }
}

/// The piece's stats as read, each marked by how much the shown role values it, and why.
struct StatTable: View {
  let breakdown: StatBreakdown
  /// Who the weights are for: a character's name or a profile's. Nil when nothing weighs the
  /// lines: they show as read, with their roll counts.
  let subject: String?
  /// The main stat fits the role; a profile has no fit to show.
  var mainFits: Bool?

  var body: some View {
    VStack(alignment: .leading, spacing: 5) {
      HStack(alignment: .firstTextBaseline) {
        Text(subject.map { "AS READ · FOR \($0.uppercased())" } ?? "AS READ")
          .font(.system(size: 8.5, weight: .semibold))
          .foregroundStyle(.secondary).lineLimit(1)
        Spacer(minLength: 4)
        Text("check against the card").font(.system(size: 9)).foregroundStyle(.tertiary)
          .lineLimit(1)
      }
      HStack(spacing: 4) {
        Text(breakdown.main.label)
        Text("main").font(.system(size: 9)).foregroundStyle(.secondary)
        Spacer(minLength: 4)
        if let mainFits {
          Label(
            mainFits ? "\(breakdown.slot.label.lowercased()) main" : "off-build main",
            systemImage: mainFits ? "checkmark" : "xmark"
          )
          .labelStyle(TrailingIconLabelStyle())
          .foregroundStyle(mainFits ? Theme.accent : Theme.attention)
        }
      }
      .font(.caption)
      Divider().overlay(Theme.hairline)
      Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 3) {
        ForEach(Array(breakdown.lines.enumerated()), id: \.offset) { _, line in
          GridRow {
            HStack(spacing: 4) {
              Text(line.stat.label).lineLimit(1)
              if line.pending {
                Text("at +4").font(.system(size: 9)).foregroundStyle(.secondary)
              }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(line.stat.display(line.value)).monospacedDigit()
              .gridColumnAlignment(.trailing)
            if subject != nil {
              WeightPips(filled: line.pips)
            }
            Text(detail(line)).foregroundStyle(subject == nil ? .secondary : line.relevance.color)
              .gridColumnAlignment(.trailing)
          }
          .opacity(subject != nil && line.relevance == .unused ? 0.45 : 1)
          .accessibilityElement(children: .combine)
        }
      }
      .font(.caption)
      if let subject {
        Text(breakdown.summary(for: subject))
          .font(.system(size: 10.5)).foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
          .padding(.top, 2)
      }
    }
  }

  private func detail(_ line: StatLine) -> String {
    let rolls = line.rolls.map { "\($0) \($0 == 1 ? "roll" : "rolls")" }
    guard subject != nil else { return rolls ?? "" }
    return line.relevance.label + (rolls.map { " · " + $0 } ?? "")
  }
}

private struct TrailingIconLabelStyle: LabelStyle {
  func makeBody(configuration: Configuration) -> some View {
    HStack(spacing: 3) {
      configuration.icon.imageScale(.small)
      configuration.title
    }
  }
}

/// One line of the stats as read for the compact overlay, colored by what the role values.
struct StatChips: View {
  let breakdown: StatBreakdown
  /// False when nothing weighs the lines: every chip shows plain.
  var weighted = true

  var body: some View {
    HStack(spacing: 4) {
      ForEach(Array(breakdown.lines.enumerated()), id: \.offset) { _, line in
        let relevance = weighted ? line.relevance : .utility
        Text(
          "\(line.stat.shortLabel) \(line.stat.display(line.value))" + (line.pending ? " · +4" : "")
        )
        .font(.system(size: 9.5, weight: relevance == .core ? .semibold : .regular))
        .monospacedDigit()
        .foregroundStyle(relevance == .unused ? Color.secondary.opacity(0.7) : relevance.color)
        .lineLimit(1).fixedSize()
        .padding(.horizontal, 5).padding(.vertical, 1.5)
        .background(Theme.surfaceStrong, in: Capsule())
        .overlay {
          if relevance == .core { Capsule().strokeBorder(Theme.accent.opacity(0.5)) }
        }
      }
      Spacer(minLength: 0)
    }
    .accessibilityElement(children: .combine)
  }
}

/// The role's grade bands from D to S, with the piece's outcomes marked on them.
struct GradeTrackView: View {
  let track: GradeTrack
  private let barHeight: CGFloat = 12
  private let labelHeight: CGFloat = 11

  var body: some View {
    GeometryReader { proxy in
      let width = proxy.size.width
      let barTop = labelHeight + 3
      ZStack(alignment: .topLeading) {
        HStack(spacing: 0) {
          ForEach(track.zones, id: \.tier) { zone in
            let zoneWidth = max(0, (zone.end - zone.start) * width)
            Theme.tier(zone.tier).opacity(zone.tier == .d ? 0.3 : 0.55)
              .frame(width: zoneWidth, height: barHeight)
              .overlay {
                if zoneWidth >= 12 {
                  Text(zone.tier.rawValue)
                    .font(.system(size: 9, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.hud.opacity(0.85))
                }
              }
          }
        }
        .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
        .offset(y: barTop)
        ForEach(Array(track.markers.enumerated()), id: \.offset) { _, marker in
          let x = marker.position * width
          let emphasized = marker.emphasized
          RoundedRectangle(cornerRadius: 1)
            .fill(marker.kinds == [.now] ? Color.secondary : Color.primary)
            .frame(width: emphasized ? 2.5 : 1.5, height: barHeight + 6)
            .offset(x: x - (emphasized ? 1.25 : 0.75), y: barTop - 3)
          if let row = marker.row {
            Text(marker.label)
              .font(.system(size: 9, weight: emphasized ? .bold : .regular))
              .foregroundStyle(emphasized ? Color.primary : .secondary)
              .lineLimit(1).fixedSize()
              .position(
                x: marker.labelCenter * width,
                y: row == 0 ? labelHeight / 2 : barTop + barHeight + 3 + labelHeight / 2)
          }
        }
      }
    }
    .frame(height: labelHeight * 2 + barHeight + 6)
    .accessibilityElement()
    .accessibilityLabel(
      track.markers.map { "\($0.label) \($0.tier.rawValue)" }.joined(separator: ", "))
  }
}
