#if LETTERS // Letters are archived for now: see README, "Bringing letters back".
import SwiftUI

struct LetterView: View {
    var letter: Letter
    var onHeart: () -> Void = {}
    var onKeep: () -> Void = {}

    @State private var hearted = false

    var body: some View {
        ScreenScroll(background: .peach) {
            VStack(spacing: 18) {
                HStack {
                    CircleIconButton(icon: .close, label: "Close letter", iconSize: 20, fill: .cream) { onKeep() }
                    Text(letter.arrivalCaption)
                        .font(FontFamily.nunito(14, .bold, relativeTo: .footnote))
                        .foregroundStyle(Color(hex: "#5A4436"))
                        .frame(maxWidth: .infinity)
                    Color.clear.frame(width: 44, height: 44)
                }

                VStack(alignment: .leading, spacing: 16) {
                    if let data = letter.photo, let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 190)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .accessibilityLabel("A photo with the letter")
                    }
                    Text(letter.body)
                        .font(.handwriting)
                        .lineHeight(1.25, fontSize: 27)
                        .foregroundStyle(Color.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                    Text(letter.signOff)
                        .font(.signature)
                        .foregroundStyle(Color.ink)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 24)
                .padding(.horizontal, 22)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(Color.paper, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .cardBorder(24)

                VStack(spacing: 12) {
                    PrimaryButton(title: isHearted ? "Heart sent" : "Send a heart back", icon: .heart) {
                        hearted = true
                        onHeart()
                    }
                    .disabled(isHearted)
                    SecondaryButton(title: "Keep in mailbox", fill: .cream, action: onKeep)
                }
            }
            .screenPadding()
            .padding(.top, 16) // A sheet starts below the status bar.
        }
        .sensoryFeedback(.success, trigger: hearted)
    }

    private var isHearted: Bool { hearted || letter.heartedAt != nil }
}
#endif
