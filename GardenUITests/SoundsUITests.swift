import XCTest

final class SoundsUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testPresetsAndMixer() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "sounds"]
        app.launch()

        let fire = app.buttons["Crackling fire"]
        XCTAssertTrue(fire.waitForExistence(timeout: 10))
        fire.tap()
        XCTAssertTrue(app.buttons["Crackling fire"].waitForExistence(timeout: 3))
        sleep(2)
        app.buttons["Ocean waves"].tap() // crossfade to another preset
        sleep(2)

        app.buttons["Make a new mix"].tap()
        let preview = app.buttons["Preview mix"]
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        preview.tap()
        sleep(3)
        let rain = app.otherElements["Rain volume"].firstMatch
        if rain.exists { rain.swipeLeft() }
        sleep(1)

        let name = app.textFields.firstMatch
        name.tap()
        name.typeText("Test nook")
        app.buttons["Save mix"].tap()

        XCTAssertTrue(app.staticTexts["Test nook"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.state, .runningForeground)
    }
}
