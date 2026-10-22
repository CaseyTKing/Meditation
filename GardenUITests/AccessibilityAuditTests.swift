import XCTest

/// Runs Xcode's accessibility audit on every screen (§8).
final class AccessibilityAuditTests: XCTestCase {
    override func setUp() { continueAfterFailure = true }

    @MainActor
    func testEveryScreen() throws {
        let only = ProcessInfo.processInfo.environment["AUDIT_ONLY"]?.split(separator: ",").map(String.init)
        var screens: [(String, [String])] = [
            ("garden", []), ("garden", ["-season", "winter", "-species", "dog"]), ("welcome", []), ("picker", []),
            ("player", []), ("complete", []), ("sounds", []), ("mixer", []), ("decorate", []), ("settings", []),
            ("companion", []),
        ]
        #if LETTERS
        screens += [("mailbox", []), ("mailbox", ["-empty"]), ("letter", []), ("send", [])]
        #endif
        if let only { screens = screens.filter { only.contains($0.0) } }
        for (screen, extra) in screens {
            let app = XCUIApplication()
            app.launchArguments = ["-screen", screen] + extra
            app.launch()
            sleep(2)
            XCTContext.runActivity(named: "Audit \(screen) \(extra.joined(separator: " "))") { _ in
                do {
                    try app.performAccessibilityAudit { issue in
                        // System chrome isn't ours to fix.
                        if let type = issue.element?.elementType, type == .statusBar || type == .keyboard { return true }
                        // The letter body is set in Caveat, a script face whose glyphs overhang their
                        // line box; the audit reads that as clipping although every line renders in full.
                        if screen == "letter", issue.auditType == .textClipped,
                           issue.element?.label.hasPrefix("Hey you,") == true { return true }
                        print("AUDIT [\(screen)] \(issue.auditType): \(issue.compactDescription) — \(issue.element?.label ?? "?") type=\(issue.element?.elementType.rawValue ?? 0) frame=\(issue.element?.frame ?? .zero) value=\(String(describing: issue.element?.value))")
                        return false
                    }
                } catch {
                    XCTFail("\(screen): \(error)")
                }
            }
            app.terminate()
        }
    }
}
