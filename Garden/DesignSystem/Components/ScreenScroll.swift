import SwiftUI

/// A screen container: content fills at least the visible height (so spacers push
/// the bottom buttons down like the mock) and scrolls when it doesn't fit.
struct ScreenScroll<Content: View>: View {
    var background: Color = .cream
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                content.frame(minHeight: proxy.size.height, alignment: .top)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
        }
        .background(background.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}
