import SwiftUI

struct CompleteView: View {
    @Environment(AppState.self) private var app
    var result: SessionResult
    @State private var mood: Mood?
    var onMood: (Mood) -> Void = { _ in }
    var onPlant: () -> Void = {}
    var onHome: () -> Void = {}

    var body: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 22) {
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(Color.peach)
                    .frame(height: 280)
                    .overlay {
                        HeartsCompanionView(appearance: app.companion).frame(width: 270, height: 204)
                    }

                VStack(spacing: 10) {
                    Text("Lovely. \(minutes) \(result.config.type.adjective) minutes.")
                        .font(.displayTitle).lineHeight(1.15, fontSize: 30)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(Color.ink)
                        .accessibilityAddTraits(.isHeader)
                    if result.seedsEarned > 0 {
                        SuccessPill(text: "+\(result.seedsEarned) seeds for your garden")
                    }
                }
                .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: 10) {
                    Text("How do you feel now?").font(.sectionTitle).foregroundStyle(Color.ink)
                    FlowLayout(spacing: 8) {
                        ForEach(Mood.allCases, id: \.self) { m in
                            MoodChip(title: m.title, isSelected: mood == m) {
                                mood = m
                                onMood(m)
                            }
                        }
                    }
                }

                Spacer(minLength: 0)

                VStack(spacing: 12) {
                    PrimaryButton(title: "Plant your seeds", action: onPlant)
                    SecondaryButton(title: "Back to the garden", action: onHome)
                }
            }
            .screenPadding()
        }
        .sensoryFeedback(.selection, trigger: mood) { _, _ in app.settings.haptics }
    }

    /// Minutes actually sat, for sessions ended early.
    private var minutes: Int {
        max(1, min(result.config.minutes, Int((Double(result.completedSeconds) / 60).rounded())))
    }
}

/// Wraps children onto new lines (chips).
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(proposal: proposal, subviews: subviews)
        return CGSize(width: proposal.width ?? rows.map(\.width).max() ?? 0,
                      height: rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, rows.count - 1)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(proposal: ProposedViewSize(width: bounds.width, height: nil), subviews: subviews) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row { var indices: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> [Row] {
        let maxWidth = proposal.width ?? .infinity
        var rows: [Row] = [Row()]
        for (i, subview) in subviews.enumerated() {
            let size = subview.sizeThatFits(.unspecified)
            if !rows[rows.count - 1].indices.isEmpty && rows[rows.count - 1].width + spacing + size.width > maxWidth {
                rows.append(Row())
            }
            var row = rows[rows.count - 1]
            row.width += (row.indices.isEmpty ? 0 : spacing) + size.width
            row.height = max(row.height, size.height)
            row.indices.append(i)
            rows[rows.count - 1] = row
        }
        return rows
    }
}
