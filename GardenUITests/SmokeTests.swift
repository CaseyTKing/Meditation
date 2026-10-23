import XCTest

/// Walks the main flow: Welcome → Garden → Meditate → Player → Complete → Decorate → Garden.
final class SmokeTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testMainFlow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-freshInstall", "-timeScale", "60"]
        app.launch()

        // Welcome: pick a dog, name it, begin.
        XCTAssertTrue(app.staticTexts["Hello, I'm your garden cat"].waitForExistence(timeout: 10))
        let dog = app.buttons["Dog"]
        XCTAssertTrue(dog.waitForExistence(timeout: 5))
        waitUntilHittable(dog)
        dog.tap()
        // The first tap into a just-presented cover is occasionally dropped by XCUITest.
        if !app.staticTexts["Hello, I'm your garden pup"].waitForExistence(timeout: 2) { dog.tap() }
        let pup = app.staticTexts["Hello, I'm your garden pup"].waitForExistence(timeout: 5)
        if !pup { snap(app, "smoke-fail") }
        XCTAssertTrue(pup)
        let name = app.textFields.firstMatch
        name.tap()
        name.typeText("Honey\n")
        app.swipeUp()
        app.buttons["Let's begin"].tap()

        // Garden.
        XCTAssertTrue(app.buttons["Meditate"].waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, "5 seeds").exists)

        // Session picker: Calm, 3 minutes.
        app.buttons["Meditate"].tap()
        XCTAssertTrue(app.staticTexts["Drift off with the pup"].waitForExistence(timeout: 5))
        app.buttons["3 minutes"].tap()
        app.buttons["Start · 3 min"].tap()

        // Player, then Complete (3 minutes at 60× ≈ 3 s).
        XCTAssertTrue(app.staticTexts["The pup breathes with you"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Lovely. 3 calm minutes."].waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["+2 seeds for your garden"].exists, "1 seed + the first-of-the-day bonus")
        app.buttons["Calm"].tap()
        app.buttons["Plant your seeds"].tap()

        // Decorate with 7 seeds: place a toadstool.
        XCTAssertTrue(element(app, "7 seeds").waitForExistence(timeout: 5))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Toadstool'")).firstMatch.tap()
        app.otherElements["Garden preview"].firstMatch
            .coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.85)).tap()
        XCTAssertTrue(element(app, "5 seeds").waitForExistence(timeout: 5))

        // Back to the garden.
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Meditate"].waitForExistence(timeout: 5))
    }

    @MainActor
    private func waitUntilHittable(_ element: XCUIElement, timeout: TimeInterval = 5) {
        let end = Date().addingTimeInterval(timeout)
        while !element.isHittable && Date() < end { usleep(100_000) }
    }

    @MainActor
    private func snap(_ app: XCUIApplication, _ name: String) {
        try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/Users/casey/Documents/AI_Brain/Meditation/code/shots/\(name).png"))
    }

    @MainActor
    private func element(_ app: XCUIApplication, _ label: String) -> XCUIElement {
        app.descendants(matching: .any)[label].firstMatch
    }
}
