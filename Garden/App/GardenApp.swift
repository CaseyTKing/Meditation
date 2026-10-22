import SwiftUI

@main
struct GardenApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var app = GardenApp.makeState()
    #if DEBUG
    /// Read once: the scene body re-evaluates, and each read builds fresh sample state.
    @State private var debugScreen = DebugScreen.requested
    #endif

    @MainActor
    private static func makeState() -> AppState {
        do {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-freshInstall") {
                return AppState(store: try Store(inMemory: true))
            }
            #endif
            return AppState(store: try Store())
        } catch {
            // Without storage the app still works for this launch.
            print("Couldn't open the store: \(error)")
            return AppState()
        }
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if let screen = debugScreen {
                screen.view
            } else {
                RootView().environment(app)
            }
            #else
            RootView().environment(app)
            #endif
        }
        #if DEBUG
        .onChange(of: scenePhase, initial: true) { _, _ in
            if ProcessInfo.processInfo.arguments.contains("-renderIcon") { AppIconArt.export() }
        }
        #endif
        .onChange(of: scenePhase, initial: true) { _, phase in
            guard phase == .active else { return }
            AppDelegate.app = app
            app.seasons.start()
            #if LETTERS
            Task { await app.letterService.refresh() }
            #endif
        }
    }
}

#if DEBUG
/// `-screen <name> [-season winter] [-species dog] [-empty]` launch arguments, for simulator screenshots.
@MainActor
enum DebugScreen {
    case components, illustrations(IllustrationGallery.Section), app(AppState)

    static var requested: DebugScreen? {
        let args = ProcessInfo.processInfo.arguments
        func value(_ flag: String) -> String? {
            guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
            return args[i + 1]
        }
        guard let name = value("-screen") else { return nil }
        if name == "components" { return .components }
        if let section = IllustrationGallery.Section(rawValue: name) { return .illustrations(section) }

        let state = AppState.sample(season: value("-season").flatMap(Season.init(rawValue:)),
                                    unread: !args.contains("-read"))
        if value("-species") == "dog" { state.companion = .defaultDog }
        if args.contains("-empty") { state.letters = [] }
        switch name {
        case "garden": break
        case "welcome": state.hasOnboarded = false
        case "picker": state.path = [.picker]
        case "player": state.activeSession = SessionConfig(type: .calm, minutes: 10, sound: .preset(.fire))
        case "complete":
            state.completedSession = SessionResult(config: SessionConfig(type: .calm, minutes: 10, sound: .preset(.fire)),
                                                   completedSeconds: 600, seedsEarned: 3)
        case "sounds": state.path = [.sounds(pickerMode: false)]
        case "mixer": state.path = [.mixer(nil)]
        case "decorate": state.path = [.decorate]
        #if LETTERS
        case "mailbox": state.path = [.mailbox]
        case "letter": state.openLetter = state.letters.first
        case "send": state.path = [.sendLetter]
        #endif
        case "settings": state.path = [.settings]
        case "companion": state.path = [.companion]
        default: return nil
        }
        return .app(state)
    }

    @ViewBuilder var view: some View {
        switch self {
        case .components: ComponentGallery()
        case .illustrations(let section): IllustrationGallery(section: section)
        case .app(let state): RootView().environment(state)
        }
    }
}
#endif

#if DEBUG
/// The app icon: the sleeping companion on a peach circle (§10). `-renderIcon` writes
/// `AppIcon.png` (1024 px) to Documents so it can be copied into the asset catalog.
struct AppIconArt: View {
    var body: some View {
        ZStack {
            Color.cream
            Circle().fill(Color.peach).padding(64)
            CompanionView(appearance: .defaultCat, pose: .sleeping)
                .frame(width: 760)
                .offset(y: 30)
        }
        .frame(width: 1024, height: 1024)
        .environment(\.season, .autumn)
    }

    @MainActor
    static func export() {
        let renderer = ImageRenderer(content: AppIconArt())
        renderer.scale = 1
        guard let data = renderer.uiImage?.pngData() else { return }
        try? data.write(to: URL.documentsDirectory.appending(path: "AppIcon.png"))
        print("Icon written to \(URL.documentsDirectory.path())")
    }
}
#endif
