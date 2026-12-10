import XCTest

/// Times opening and closing the note card (and, to compare, Your notes and Saved verses): how long
/// each frame took while it happened, from the app's frame meter. Nothing is asked of the app while a
/// step is being timed, so the test itself doesn't slow the frames down. Prints lines starting "PERF".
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

    /// Resets the meter, does what's timed, waits, and reports.
    private func time(_ name: String, wait: Double = 1.6, _ step: () -> Void) {
        let reset = app.buttons["HitchReset"].firstMatch, read = app.buttons["HitchRead"].firstMatch
        reset.tap()
        pause(0.3)
        step()
        pause(wait)
        read.tap()
        pause(0.3)
        let r = app.staticTexts["HitchReport"].firstMatch.label
        print("PERF \(name): \(r)")
        let a = XCTAttachment(string: r)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    func testNoteCard() {
        let id = { (b: Int, c: Int, v: Int) in (b << 16) | (c << 8) | v }
        let notes = "{\"\(id(42, 3, 16))\":{\"t\":\"God so loved the world\",\"at\":1796670370907},"
            + "\"\(id(18, 23, 1))\":{\"t\":\"The Lord is my shepherd: peace\",\"at\":1796000000000}}"
        app.launchArguments = ["-bg_style", "0", "-uitest", "YES", "-hitchlog", "YES", "-translation", "0",
                               "-likes", "\(id(18, 23, 2))=1796000000000", "-read_pos", "3", "-read_part", "0",
                               "-my_notes_b64", Data(notes.utf8).base64EncodedString()]
        app.launch()
        pause(4)
        app.buttons["Read"].firstMatch.tap()
        pause(2)

        for round in 1...3 {
            let pencil = app.buttons.matching(NSPredicate(format: "label == 'Write a note'")).allElementsBoundByIndex.first { $0.isHittable }
            guard let pencil else { XCTFail("no pencil"); return }
            let at = spot(pencil)
            time("note card open \(round)") { at.tap() }
            XCTAssertTrue(app.textViews.firstMatch.exists, "the card is open")
            let done = spot(app.buttons["Done"].firstMatch)
            time("note card close \(round)") { done.tap() }
        }

        app.buttons["Home"].firstMatch.tap()
        pause(2)
        let mine = spot(button("Your notes"))
        time("your notes page open") { mine.tap() }
        app.buttons["Home"].firstMatch.tap()
        pause(2)
        let saved = spot(button("Saved verses"))
        time("saved verses page open") { saved.tap() }
        app.buttons["Home"].firstMatch.tap()
        pause(2)
        let gear = spot(app.buttons["Settings"].firstMatch)
        time("settings open") { gear.tap() }
    }
}
