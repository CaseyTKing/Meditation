import XCTest

final class DecorateUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testBuyPlaceAndRemove() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "decorate"]
        app.launch()

        XCTAssertTrue(app.staticTexts["12 seeds"].waitForExistence(timeout: 10) || app.otherElements["12 seeds"].exists)

        card(app, "Lantern").tap()
        let garden = app.otherElements["Garden preview"].firstMatch
        XCTAssertTrue(garden.waitForExistence(timeout: 5))
        garden.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.85)).tap()
        XCTAssertTrue(seeds(app, 7).waitForExistence(timeout: 5), "Buying the lantern should cost 5")

        // Not enough seeds for the pond now.
        card(app, "Little pond").tap()
        XCTAssertTrue(app.staticTexts["You need 5 more seeds"].waitForExistence(timeout: 3))

        // Long-press the placed lantern: removed with half its price back (2).
        let lantern = garden.descendants(matching: .any)["Lantern"].firstMatch
        XCTAssertTrue(lantern.waitForExistence(timeout: 3))
        lantern.press(forDuration: 1.0)
        XCTAssertTrue(seeds(app, 9).waitForExistence(timeout: 5), "Removing should refund 2")

        // Drag a toadstool card into the garden: bought and placed.
        card(app, "Toadstool").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.4, thenDragTo: garden.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.9)))
        XCTAssertTrue(seeds(app, 7).waitForExistence(timeout: 5), "Dragging the toadstool in should cost 2")
        XCTAssertTrue(garden.descendants(matching: .any)["Toadstool"].firstMatch.waitForExistence(timeout: 3))
    }

    private func snap(_ app: XCUIApplication, _ name: String) {
        try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/Users/casey/Developer/Garden/shots/\(name).png"))
    }

    private func card(_ app: XCUIApplication, _ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func seeds(_ app: XCUIApplication, _ n: Int) -> XCUIElement {
        app.descendants(matching: .any)["\(n) seeds"].firstMatch
    }
}
