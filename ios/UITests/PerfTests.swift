import XCTest

/// Opens and closes the note card three times, then Your notes, Saved verses and Settings, waiting
/// between steps without asking anything of the app. The app (launched with -hitchlog) times the frames
/// of each and writes them to Documents/hitch.txt, which the iOS timing workflow prints.
final class PerfTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
    }

    private func pause(_ s: Double) { Thread.sleep(forTimeInterval: s) }

    private func button(_ s: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", s)).firstMatch }

    /// The middle of e, as a point to tap without looking it up again.
    private func spot(_ e: XCUIElement) -> XCUICoordinate {
        let f = e.frame
        return app.windows.firstMatch.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY))
    }

    func testNoteCard() { run([]) }

    private func run(_ extra: [String]) {
        let id = { (b: Int, c: Int, v: Int) in (b << 16) | (c << 8) | v }
        let notes = "{\"\(id(42, 3, 16))\":{\"t\":\"God so loved the world\",\"at\":1796670370907},"
            + "\"\(id(18, 23, 1))\":{\"t\":\"The Lord is my shepherd: peace\",\"at\":1796000000000}}"
        app.launchArguments = ["-bg_style", "0", "-uitest", "YES", "-hitchlog", "YES", "-translation", "0",
                               "-likes", "\(id(18, 23, 2))=1796000000000", "-read_pos", "3", "-read_part", "0",
                               "-my_notes_b64", Data(notes.utf8).base64EncodedString()] + extra
        app.launch()
        pause(4)
        app.buttons["Read"].firstMatch.tap()
        pause(2.5)

        for _ in 1...3 {
            let pencil = app.buttons.matching(NSPredicate(format: "label == 'Write a note'")).allElementsBoundByIndex.first { $0.isHittable }
            guard let pencil else { XCTFail("no pencil"); return }
            spot(pencil).tap()
            pause(2.2)
            XCTAssertTrue(app.buttons["Done"].firstMatch.exists, "the card is open")
            XCTAssertFalse(app.keyboards.firstMatch.exists, "no keyboard until you tap to write")
            spot(app.textViews.firstMatch).tap() // the keyboard comes up: timed as "keyboard"
            pause(2.2)
            XCTAssertTrue(app.keyboards.firstMatch.exists, "the keyboard came up")
            spot(app.buttons["Done"].firstMatch).tap()
            pause(2.2)
        }

        app.buttons["Home"].firstMatch.tap()
        pause(2.5)
        spot(button("Your notes")).tap()
        pause(2.2)
        app.buttons["Home"].firstMatch.tap()
        pause(2.5)
        spot(button("Saved verses")).tap()
        pause(2.2)
        app.buttons["Home"].firstMatch.tap()
        pause(2.5)
        spot(app.buttons["Settings"].firstMatch).tap()
        pause(2.2)
        app.buttons["Home"].firstMatch.tap()
        pause(2.5)
        // A verse's two translations, on a card that grows out of its button.
        app.buttons["Read"].firstMatch.tap()
        pause(2.5)
        // The one on screen (the pages above and below are ready too).
        guard let cmp = app.buttons.matching(identifier: "CompareButton").allElementsBoundByIndex.first(where: { $0.isHittable }) else {
            XCTFail("no compare button"); return
        }
        spot(cmp).tap()
        pause(2.2)
        let done = app.buttons["CompareDone"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 3) || app.buttons["Done"].firstMatch.exists, "the compare card is open")
        (done.exists ? done : app.buttons["Done"].firstMatch).tap()
        pause(1.5)
    }
}
