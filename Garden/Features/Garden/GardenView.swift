import SwiftUI

struct GardenView: View {
    @Environment(AppState.self) private var app
    @State private var wakeDate: Date?
    @State private var wakeCount = 0
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize >= .xxLarge {
                // Big text: scroll, with the scene at a fixed height.
                ScrollView { content(sceneHeight: 340).screenPadding() }
            } else {
                content(sceneHeight: nil).screenPadding()
            }
        }
        .background(Color.cream)
        .toolbar(.hidden, for: .navigationBar)
        .sensoryFeedback(.impact(weight: .light), trigger: wakeCount) { _, _ in app.settings.haptics }
    }

    private func content(sceneHeight: CGFloat?) -> some View {
        let season = app.season
        return VStack(spacing: 16) {
            header
            scene(season, height: sceneHeight)
            #if LETTERS
            if app.hasUnreadLetter {
                Button { app.path.append(.mailbox) } label: {
                    ListRow(icon: .mail, iconBg: season.palette.sky, circular: true,
                            title: "A new letter is waiting", subtitle: "Check the mailbox")
                }
                .buttonStyle(.pressable)
                .fixedSize(horizontal: false, vertical: true)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            #endif
            PrimaryButton(title: "Meditate", icon: .lotus, tint: season.palette.accent) {
                app.path.append(.picker)
            }
            .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                GardenActionButton(icon: .sounds, title: "Sounds") { app.path.append(.sounds(pickerMode: false)) }
                GardenActionButton(icon: .decorate, title: "Decorate") { app.path.append(.decorate) }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(Greeting.text()).font(.homeTitle).foregroundStyle(Color.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(app.season.subtitle).font(.subtitle).foregroundStyle(Color.inkMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(1)
            Spacer(minLength: 0)
            // 32 pt gear (§10) with a 44 pt hit area.
            Button { app.path.append(.settings) } label: {
                IconView(icon: .gear, size: 24)
                    .foregroundStyle(Color.ink)
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle().inset(by: -6))
            }
            .buttonStyle(.pressable)
            .accessibilityLabel("Settings")
            SeedsBadge(count: app.seedBalance).fixedSize()
        }
    }

    private func scene(_ season: Season, height: CGFloat?) -> some View {
        GardenScene(season: season, decorations: app.decorations, companion: app.companion,
                    hasUnreadLetter: app.hasUnreadLetter, wakeDate: wakeDate)
            .frame(maxWidth: .infinity, minHeight: height ?? 220, maxHeight: height ?? .infinity)
            .clipShape(RoundedRectangle(cornerRadius: Radius.panel, style: .continuous))
            .overlay {
                GeometryReader { proxy in
                    let t = SVGRenderer.transform(viewBox: GardenLayout.home.viewBox, contentMode: .fill,
                                                  size: proxy.size)
                    let pet = GardenLayout.home.companionRect.applying(t)
                    #if LETTERS
                    let mailbox = GardenLayout.home.mailboxRect.applying(t)
                    #endif
                    Color.clear
                        .frame(width: pet.width, height: pet.height)
                        .contentShape(Rectangle())
                        .position(x: pet.midX, y: pet.midY)
                        .onTapGesture { wake() }
                        .accessibilityElement()
                        .accessibilityLabel("Pet \(app.companion.name)")
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { wake() }
                    #if LETTERS
                    // The writer's hidden entry: hold the mailbox for 1.5 s.
                    Color.clear
                        .frame(width: mailbox.width, height: mailbox.height)
                        .contentShape(Rectangle())
                        .position(x: mailbox.midX, y: mailbox.midY)
                        .onTapGesture { app.path.append(.mailbox) }
                        .onLongPressGesture(minimumDuration: 1.5) {
                            if app.isWriter { app.path.append(.sendLetter) }
                        }
                        .accessibilityElement()
                        .accessibilityLabel("Mailbox")
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { app.path.append(.mailbox) }
                    #endif
                }
            }
    }

    private func wake() {
        wakeDate = .now
        wakeCount += 1
    }
}

enum Greeting {
    /// Good morning 5–12, afternoon 12–17, evening 17–22, night 22–5.
    static func text(at date: Date = .now, calendar: Calendar = .current) -> String {
        switch calendar.component(.hour, from: date) {
        case 5..<12: "Good morning"
        case 12..<17: "Good afternoon"
        case 17..<22: "Good evening"
        default: "Good night"
        }
    }

    /// The Session picker subtitle.
    static func need(at date: Date = .now, calendar: Calendar = .current) -> String {
        switch calendar.component(.hour, from: date) {
        case 5..<12: "What do you need this morning?"
        case 12..<17: "What do you need this afternoon?"
        default: "What do you need tonight?"
        }
    }
}
