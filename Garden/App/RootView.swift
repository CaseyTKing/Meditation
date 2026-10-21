import SwiftUI

struct RootView: View {
    var body: some View {
        #if DEBUG
        if let screen = DebugScreen.requested {
            screen.view
        } else {
            ComponentGallery()
        }
        #else
        ComponentGallery()
        #endif
    }
}

#if DEBUG
/// `-screen <name>` launch argument, for simulator screenshots.
enum DebugScreen {
    case components, illustrations(IllustrationGallery.Section)

    static var requested: DebugScreen? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-screen"), i + 1 < args.count else { return nil }
        let name = args[i + 1]
        if name == "components" { return .components }
        if let section = IllustrationGallery.Section(rawValue: name) { return .illustrations(section) }
        return nil
    }

    @ViewBuilder var view: some View {
        switch self {
        case .components: ComponentGallery()
        case .illustrations(let section): IllustrationGallery(section: section)
        }
    }
}
#endif
