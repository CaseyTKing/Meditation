#if LETTERS // Letters are archived for now: see README, "Bringing letters back".
import SwiftUI

struct MailboxView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        let unread = app.unreadLetters
        let earlier = app.letters.filter { $0.isDelivered && !$0.isUnread }
            .sorted { ($0.deliveredAt ?? .distantPast) > ($1.deliveredAt ?? .distantPast) }
        ScreenScroll {
            VStack(alignment: .leading, spacing: 20) {
                ScreenHeader(title: "Mailbox") {
                    if !unread.isEmpty { Badge(text: "\(unread.count) new") }
                }

                if let letter = unread.first {
                    Button { app.openLetter = letter } label: {
                        VStack(spacing: 16) {
                            EnvelopeView(seal: letter.seal.color, particle: app.season.palette.particle)
                                .frame(width: 200, height: 140)
                            VStack(spacing: 4) {
                                Text("A letter for you").font(.cardTitle)
                                Text("Sealed with love. Tap to open.")
                                    .font(FontFamily.nunito(15, .semibold, relativeTo: .subheadline))
                                    .foregroundStyle(Color.inkMuted)
                            }
                        }
                        .foregroundStyle(Color.ink)
                        .padding(.vertical, 28)
                        .padding(.horizontal, 20)
                        .frame(maxWidth: .infinity)
                        .background(Color.peach, in: RoundedRectangle(cornerRadius: Radius.panel, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: Radius.panel, style: .continuous))
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel("A letter for you, \(letter.title). Sealed with love.")
                    .accessibilityHint("Opens the letter")
                }

                if earlier.isEmpty && unread.isEmpty {
                    emptyState
                } else if !earlier.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Earlier letters").font(.sectionTitle).foregroundStyle(Color.ink)
                        ForEach(earlier) { letter in
                            Button { app.openLetter = letter } label: {
                                ListRow(title: letter.title,
                                        subtitle: RelativeDay.string(for: letter.deliveredAt ?? letter.createdAt)) {
                                    IconTile(icon: .mailOpen, fill: .sand, iconSize: 20)
                                } trailing: { Chevron() }
                            }
                            .buttonStyle(.pressable)
                        }
                    }
                }
            }
            .screenPadding()
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            CompanionView(appearance: app.companion, pose: .sleeping).frame(width: 200)
            Text("No letters yet. Something lovely is on its way.")
                .font(.body16).foregroundStyle(Color.inkMuted).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}
#endif
