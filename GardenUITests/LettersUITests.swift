#if LETTERS // Letters are archived for now: see README, "Bringing letters back".
import XCTest

final class LettersUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    @MainActor
    func testWriteDeliverReadAndHeart() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-screen", "garden", "-read"]
        app.launch()

        // The hidden entry: hold the mailbox.
        let mailbox = app.descendants(matching: .any)["Mailbox"].firstMatch
        XCTAssertTrue(mailbox.waitForExistence(timeout: 10))
        mailbox.press(forDuration: 1.8)
        XCTAssertTrue(app.staticTexts["Write a letter"].waitForExistence(timeout: 5))

        let title = app.textFields.firstMatch
        title.tap()
        title.typeText("Open when you smile")
        let body = app.textViews.firstMatch.exists ? app.textViews.firstMatch : app.textFields.element(boundBy: 1)
        body.tap()
        body.typeText("Hey you, I hope today was gentle.")
        app.buttons["Right now"].tap()
        app.buttons["Seal and send"].tap()
        XCTAssertTrue(app.staticTexts["A new letter is waiting"].waitForExistence(timeout: 8))

        app.staticTexts["A new letter is waiting"].tap()
        let hero = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'A letter for you'")).firstMatch
        XCTAssertTrue(hero.waitForExistence(timeout: 5))
        hero.tap()
        XCTAssertTrue(app.staticTexts["Hey you, I hope today was gentle."].waitForExistence(timeout: 5))
        app.buttons["Send a heart back"].tap()
        XCTAssertTrue(app.buttons["Heart sent"].waitForExistence(timeout: 3))
        app.buttons["Keep in mailbox"].tap()

        // Read now: it moves to Earlier letters.
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Open when you smile'"))
            .firstMatch.waitForExistence(timeout: 5))
    }
}
#endif
