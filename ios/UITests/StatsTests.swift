import XCTest

/// The streak, reading progress, the notes behind the info button and Clear progress.
final class StatsTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
    }

    /// Today as the app counts it: days since 1 January 1970 on the phone's calendar.
    private var today: Int {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: Date())
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        return Int((utc.date(from: parts)!.timeIntervalSince1970 / 86_400).rounded())
    }

    private func launch(days: [Int] = [], read: String = "", theme: String = "0", pos: Int = 0, extra: [String] = []) {
        app.terminate()
        app.launchArguments = ["-bg_style", theme, "-uitest", "YES", "-likes", "", "-read_pos", String(pos), "-read_part", "0",
                               "-days_opened", days.map { String(today - $0) }.joined(separator: ","),
                               "-read_verses", read] + extra
        app.launch()
        pause(4)
    }

    private func pause(_ s: Double) { Thread.sleep(forTimeInterval: s) }

    /// Scrolls Home until e is clear of the bottom bar: a long verse of the day pushes the rows below it.
    private func reveal(_ e: XCUIElement) {
        let h = app.windows.firstMatch.frame.height
        for _ in 0..<5 where e.exists && e.frame.maxY > h - 130 {
            point(0.5, 0.62).press(forDuration: 0.05, thenDragTo: point(0.5, 0.42), withVelocity: 400, thenHoldForDuration: 0.3)
            pause(0.6)
        }
    }

    private func homeTap(_ label: String) {
        let e = button(label)
        reveal(e)
        e.tap()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }

    private func flick(_ dir: Int, y: CGFloat = 0.45) {
        point(dir > 0 ? 0.75 : 0.3, y).press(forDuration: 0.02, thenDragTo: point(dir > 0 ? 0.3 : 0.75, y), withVelocity: 1400, thenHoldForDuration: 0)
        pause(1)
    }

    private func button(_ s: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", s)).firstMatch }
    private func text(_ s: String) -> XCUIElement { app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", s)).firstMatch }
    private var onHome: Bool { app.staticTexts["Verse Feed"].exists }
    private var infoButton: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == 'Notes'")).allElementsBoundByIndex.first { $0.isHittable } ?? app.buttons["Notes"].firstMatch
    }

    /// The notes behind the info button: they open inside the verse's box, scroll past six lines,
    /// link to verses, and close again.
    func test6Notes() {
        launch(days: [1], extra: ["-translation", "0"]) // the WEB has a footnote on Genesis 1:1
        app.buttons["Read"].firstMatch.tap(); pause(1.5)
        XCTAssertTrue(text("GENESIS 1:1").exists)
        infoButton.tap(); pause(1.5)
        let verse = text("GENESIS 1:1").frame // the box grows around its middle, so measure it open
        XCTAssertEqual(infoButton.value as? String, "Open")
        XCTAssertTrue(text("WEB FOOTNOTES").exists, "the translation's footnotes")
        XCTAssertTrue(text("TYNDALE OPEN STUDY NOTES").exists, "and Tyndale's notes, headed by their source")
        XCTAssertLessThan(text("WEB FOOTNOTES").frame.minY, text("TYNDALE OPEN STUDY NOTES").frame.minY)
        XCTAssertGreaterThan(text("WEB FOOTNOTES").frame.minY, verse.maxY + 100, "below the verse")
        let notes = app.descendants(matching: .any)["notes"].firstMatch
        XCTAssertTrue(notes.exists)
        XCTAssertEqual(notes.frame.height, 6 * 21 + 22, accuracy: 3, "six lines and a heading, then it scrolls")
        XCTAssertLessThan(infoButton.frame.maxY, app.buttons["Home"].firstMatch.frame.minY, "all on screen")
        shot("notes-open")
        let label = text("TYNDALE OPEN STUDY NOTES").frame.minY
        notes.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).press(forDuration: 0.05, thenDragTo: notes.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)), withVelocity: 300, thenHoldForDuration: 0.2)
        pause(1.5)
        XCTAssertTrue(text("GENESIS 1:1").exists, "a swipe on the notes leaves the verse")
        XCTAssertLessThan(text("TYNDALE OPEN STUDY NOTES").frame.minY, label - 40, "and scrolls them")
        shot("notes-scrolled")
        infoButton.tap(); pause(1.5)
        XCTAssertFalse(text("TYNDALE OPEN STUDY NOTES").exists, "tapping info again closes them")
        XCTAssertEqual(infoButton.value as? String, "Closed")

        // A link opens that verse in Read: John 3:16 (BSB, verse 26,126) links to 1 John 4:9 on the
        // second line of Tyndale's note, in view without scrolling.
        launch(days: [1], pos: 26_126, extra: ["-translation", "1"])
        app.buttons["Read"].firstMatch.tap(); pause(1.5)
        XCTAssertTrue(text("JOHN 3:16").exists)
        infoButton.tap(); pause(1.5)
        shot("notes-john")
        // SwiftUI shows a note as one text element (its links aren't elements of their own), so tap
        // where "1 Jn 4:9-10" is: the end of the note's second line (of four, at this width).
        let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'The truth that God loved the world'")).firstMatch
        XCTAssertTrue(note.exists, "Tyndale's note on John 3:16")
        var opened = false
        for dx in [0.74, 0.82, 0.66] where note.exists && !opened {
            note.coordinate(withNormalizedOffset: CGVector(dx: dx, dy: 0.375)).tap(); pause(2)
            opened = text("1 JOHN 4:9").exists
        }
        XCTAssertTrue(opened, "the link opened 1 John 4:9")
        if !opened { return }

        // A swipe outside the notes (below the buttons) moves on; the next verse starts closed.
        infoButton.tap(); pause(1.5)
        let below = (infoButton.frame.maxY + app.buttons["Home"].firstMatch.frame.minY) / 2 / app.windows.firstMatch.frame.height
        point(0.5, below).press(forDuration: 0.02, thenDragTo: point(0.5, below - 0.35), withVelocity: 1400, thenHoldForDuration: 0)
        pause(1.5)
        XCTAssertTrue(text("1 JOHN 4:10").exists, "next verse")
        XCTAssertFalse(text("TYNDALE OPEN STUDY NOTES").exists && text("TYNDALE OPEN STUDY NOTES").isHittable, "its notes start closed")
    }

    func test1Home() {
        launch(days: [40, 39, 38, 20, 6, 5, 4, 3, 2, 1])
        XCTAssertTrue(button("Streak: 7 days").exists, "opening counts today: 7 in a row")
        XCTAssertTrue(button("Statistics: 0% of the Bible read").exists)
        let st = button("Streak"), pr = button("Statistics"), gear = app.buttons["Settings"].firstMatch
        XCTAssertEqual(st.frame.midY, gear.frame.midY, accuracy: 1, "the streak sits beside the gear")
        XCTAssertEqual(gear.frame.minX - st.frame.maxX, 10, accuracy: 1.5)
        XCTAssertEqual(st.frame.height, 44, accuracy: 1)
        let start = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Continue reading' OR label BEGINSWITH 'Start reading'")).firstMatch
        XCTAssertEqual(pr.frame.minY - start.frame.maxY, 10, accuracy: 1.5, "progress right under Start reading")
        XCTAssertLessThan(pr.frame.maxY, button("Topics").frame.minY)
        XCTAssertFalse(app.buttons["Notes"].exists, "no info button on Home")
        shot("home")

        // Next to each verse: the pencil for your own note, the info button, Share, then Compare at the far right.
        app.buttons["Read"].firstMatch.tap(); pause(1.5)
        let info = infoButton
        let share = app.buttons.matching(NSPredicate(format: "label == 'Share'")).allElementsBoundByIndex.first { $0.isHittable } ?? app.buttons["Share"].firstMatch
        let pencil = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Write a note' OR label BEGINSWITH 'Your note'")).allElementsBoundByIndex.first { $0.isHittable } ?? app.buttons["Write a note"].firstMatch
        XCTAssertTrue(info.exists)
        XCTAssertTrue(pencil.exists)
        XCTAssertEqual(info.frame.midY, share.frame.midY, accuracy: 1.5, "in the verse's row of buttons")
        XCTAssertEqual(pencil.frame.midY, share.frame.midY, accuracy: 1.5, "the pencil too")
        let compare = app.buttons.matching(identifier: "CompareButton").allElementsBoundByIndex.first { $0.isHittable } ?? app.buttons["CompareButton"].firstMatch
        XCTAssertEqual(compare.frame.midY, share.frame.midY, accuracy: 1.5, "Compare too")
        XCTAssertEqual(info.frame.minX - pencil.frame.maxX, 8, accuracy: 1.5, "info right of the pencil")
        XCTAssertEqual(share.frame.minX - info.frame.maxX, 8, accuracy: 1.5, "Share right of info")
        XCTAssertEqual(compare.frame.minX - share.frame.maxX, 8, accuracy: 1.5, "Compare right of Share, at the far right")
        app.buttons["Home"].firstMatch.tap(); pause(1.5)

        // The streak's page.
        button("Streak").tap(); pause(1.5)
        XCTAssertTrue(text("7 days in a row").exists)
        XCTAssertTrue(text("Current").exists && text("Longest").exists && text("Days opened").exists)
        XCTAssertTrue(text("11").exists || text("Days opened").label.contains("11"), "days opened")
        XCTAssertGreaterThanOrEqual(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'opened on'")).count, 2, "months")
        shot("streak")
        flick(-1); XCTAssertTrue(onHome, "swipe right: home")
        button("Streak").tap(); pause(1.5)
        point(0.01, 0.5).press(forDuration: 0.02, thenDragTo: point(0.6, 0.5), withVelocity: 600, thenHoldForDuration: 0.3); pause(1)
        XCTAssertTrue(onHome, "from the left edge: home")
        button("Streak").tap(); pause(1.5)
        app.buttons["Back"].firstMatch.tap(); pause(1.5)
        XCTAssertTrue(onHome, "back arrow")
    }

    func test2Reading() {
        launch(days: [1])
        XCTAssertTrue(button("Streak: 2 days").exists)
        button("Streak").tap(); pause(1.5)
        flick(1); pause(0.5) // left from the streak: on to Read
        XCTAssertTrue(text("GENESIS 1:1").exists, "Read")
        for _ in 0..<3 { app.windows.firstMatch.swipeUp(velocity: .fast); pause(1) }
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        button("Statistics").tap(); pause(2)
        XCTAssertTrue(text("4 of ").exists, "four verses read")
        shot("stats-4")
        flick(-1); XCTAssertTrue(onHome)

        // Peeking at Read without going there counts nothing.
        launch(days: [], read: "")
        point(0.8, 0.45).press(forDuration: 0.02, thenDragTo: point(0.65, 0.45), withVelocity: 300, thenHoldForDuration: 0.4); pause(1)
        XCTAssertTrue(onHome, "a short drag goes back")
        button("Statistics").tap(); pause(1.5)
        XCTAssertTrue(text("0 of ").exists, "peeking counts nothing")

        // Counted by book, chapter and verse; the bars fill to each book's share.
        launch(days: [], read: "0.1=ffffffff;42.3=ffff;65.22=fffffff")
        XCTAssertTrue(button("Statistics: 0.2% of the Bible read").exists)
        button("Statistics").tap(); pause(2.5)
        XCTAssertTrue(text("68 of ").exists)
        app.swipeUp(); pause(1)
        button("Old Testament").tap(); pause(2)
        XCTAssertTrue(app.descendants(matching: .any)["Genesis: 2% read"].exists, "Genesis")
        XCTAssertTrue(app.descendants(matching: .any)["Exodus: 0% read"].exists, "Exodus")
        shot("old-testament")
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        button("Statistics").tap(); pause(2)
        app.swipeUp(); pause(1)
        button("New Testament").tap(); pause(2)
        XCTAssertTrue(app.descendants(matching: .any)["John: 1.8% read"].exists, "John")
        app.swipeUp(); app.swipeUp(); pause(1)
        XCTAssertTrue(app.descendants(matching: .any)["Revelation: 5.1% read"].exists, "Revelation")
        shot("new-testament")
    }

    func test3ClearProgress() {
        launch(days: [], read: "0.1=ff")
        app.buttons["Settings"].firstMatch.tap(); pause(1.5)
        shot("settings")
        let clear = button("Clear progress")
        app.revealInSettings(clear) // Reading progress is near the end of the page
        XCTAssertTrue(text("READING PROGRESS").exists || text("Reading progress").exists)
        XCTAssertTrue(text("8 verses read").exists)
        shot("settings-progress")
        // Tap, slide all the way right, then all the way back. Nothing short of that clears.
        func slide(_ from: CGFloat, _ to: CGFloat) {
            let b = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Slide'")).firstMatch // the armed one
            b.coordinate(withNormalizedOffset: CGVector(dx: from, dy: 0.5))
                .press(forDuration: 0.05, thenDragTo: b.coordinate(withNormalizedOffset: CGVector(dx: to, dy: 0.5)),
                       withVelocity: 600, thenHoldForDuration: 0.1)
            pause(0.8)
        }
        clear.tap(); pause(0.6)
        XCTAssertTrue(button("Slide right").exists, "a tap arms it")
        shot("clear-armed")
        button("Slide right").tap(); pause(0.6)
        XCTAssertTrue(text("8 verses read").exists, "a second tap doesn't clear")
        XCTAssertTrue(button("Slide right").exists, "still armed")
        slide(0.08, 0.5)
        XCTAssertTrue(button("Slide right").exists, "half way: the knob goes back")
        slide(0.08, 0.99)
        XCTAssertTrue(text("Slide back to clear").exists, "all the way right: now back")
        shot("clear-back")
        XCTAssertTrue(text("8 verses read").exists, "not yet cleared")
        slide(0.92, 0.5)
        XCTAssertTrue(text("Slide back to clear").exists, "half way back: stays at the right")
        XCTAssertTrue(text("8 verses read").exists, "still not cleared")
        slide(0.92, 0.01)
        XCTAssertTrue(text("0 verses read").exists, "all the way back: cleared")
        XCTAssertTrue(text("Cleared").exists)
        shot("clear-done")
        pause(2.5)
        XCTAssertTrue(button("Clear progress").exists, "a button again")
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        XCTAssertTrue(button("Statistics: 0% of the Bible read").exists)
    }

    func test5Day() {
        let t = today
        func label(_ back: Int) -> String {
            Calendar.current.date(byAdding: .day, value: -back, to: Date())!.formatted(.dateTime.weekday(.wide).month(.wide).day())
        }
        launch(days: [3, 2, 1], extra: ["-day_stats", "\(t - 3):5:60:150;\(t - 1):12:1100:300;\(t - 2):0:4000"])
        button("Streak").tap(); pause(1.5)
        let yesterday = app.buttons[label(1)].firstMatch
        XCTAssertTrue(yesterday.exists, "a day opened can be tapped")
        yesterday.tap(); pause(1)
        XCTAssertTrue(text("12 verses read, 0.9% through the Bible, 18 min in the app").exists, "that day's details")
        shot("day")
        let before = app.buttons[label(2)].firstMatch
        before.tap(); pause(1)
        XCTAssertTrue(text("0 verses read, 0.4% through the Bible, 1 hr 6 min in the app").exists, "no reading: the total from before")
        XCTAssertFalse(text("12 verses read").exists, "only one open")
        app.buttons[label(2)].firstMatch.tap(); pause(1)
        XCTAssertFalse(text("verses read,").exists, "tapped again: closes")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label == %@", label(-3))).count, 0, "days not opened aren't buttons")
    }

    /// Your notes (search, a note's verse), Topics and a topic's feed, the recap, and Home's paired tiles.
    func test7NotesTopicsStats() {
        let id = { (b: Int, c: Int, v: Int) in (b << 16) | (c << 8) | v }
        let notes = "{\"\(id(42, 3, 16))\":{\"t\":\"God so loved the world\",\"at\":1796670370907},"
            + "\"\(id(18, 23, 1))\":{\"t\":\"The Lord is my shepherd: peace\",\"at\":1796000000000}}"
        launch(days: [1], extra: ["-my_notes_b64", Data(notes.utf8).base64EncodedString(), "-likes", "\(id(18, 23, 2))=1796000000000"])
        let saved = button("Saved verses"), mine = button("Your notes")
        reveal(mine)
        XCTAssertTrue(saved.exists && mine.exists)
        XCTAssertEqual(saved.frame.midY, mine.frame.midY, accuracy: 1, "side by side")
        XCTAssertGreaterThan(mine.frame.minX, saved.frame.maxX, "notes right of saved")
        XCTAssertTrue(text("2 notes").exists)
        shot("home-tiles")

        mine.tap(); pause(1.5)
        XCTAssertTrue(text("John 3:16").exists && text("Psalm 23:1").exists, "both notes")
        app.buttons["Search your notes"].firstMatch.tap() // a look-alike until tapped
        let search = app.textFields["Search your notes"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 2))
        search.tap(); search.typeText("peace"); pause(1)
        XCTAssertFalse(text("John 3:16").exists, "searched away")
        shot("notes-search")
        button("Psalm 23:1").tap(); pause(2)
        XCTAssertTrue(text("PSALM 23:1").exists, "the note's verse")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Your note'")).firstMatch.exists, "its pencil, written")
        flick(-1) // a swipe to the right: back to the list
        pause(1)
        XCTAssertTrue(text("Your notes").exists, "back to the list")
        app.buttons["Home"].firstMatch.tap(); pause(1.5)

        homeTap("Topics"); pause(1.5)
        XCTAssertTrue(text("Your top 10").exists)
        let first = app.buttons.matching(NSPredicate(format: "label CONTAINS 'of yours'")).firstMatch
        XCTAssertTrue(first.exists, "a topic of yours")
        shot("topics")
        let topic = first.label
        first.tap(); pause(2)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label == 'Read in context'")).firstMatch.exists, "a topic's feed")
        let verse = app.staticTexts.matching(NSPredicate(format: "label MATCHES '^[0-9A-Z ]+ [0-9]+:[0-9]+$'")).firstMatch.label
        shot("topic-feed")
        // The same topic again: the same (random) order, and the same place.
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        button(String(topic.prefix(while: { $0 != "," }))).tap(); pause(2)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label MATCHES '^[0-9A-Z ]+ [0-9]+:[0-9]+$'")).firstMatch.label, verse,
                       "the topic's order and place are kept")
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        app.buttons["Home"].firstMatch.tap(); pause(1.5)

        button("Statistics").tap(); pause(2)
        XCTAssertTrue(text("RECAP").exists || text("Recap").exists)
        app.buttons["All time"].firstMatch.tap(); pause(1)
        XCTAssertTrue(text("notes written").exists)
        XCTAssertTrue(text("MOST VIEWED TOPICS").exists)
        shot("stats-all-time")
    }

    /// The guided tour: it opens the first time, steps through Home with a spotlight, closes, and
    /// Settings plays it again.
    func test8Tour() {
        app.terminate()
        app.launchArguments = ["-bg_style", "0", "-uitest", "YES", "-tour", "YES", "-tutorial_seen", "NO", "-likes", "",
                               "-days_opened", "", "-read_pos", "999999"] // past the end: not started (a value starting with "-" would be read as a new option)
        app.launch()
        pause(5)
        let card = app.descendants(matching: .any)["TourCard"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 4), "the tour opens the first time")
        shot("tour-0")
        for k in 1..<11 {
            app.buttons["Next"].firstMatch.tap()
            pause(1.2)
            shot("tour-\(k)")
        }
        XCTAssertTrue(app.buttons["Done"].exists, "the last step")
        app.buttons["Done"].firstMatch.tap()
        pause(1)
        XCTAssertFalse(card.exists, "closed")
        app.buttons["Settings"].firstMatch.tap()
        pause(1.5)
        let replay = app.buttons["Settings Replay the tour"].firstMatch
        app.revealInSettings(replay) // the last thing on the page
        replay.tap()
        pause(1.8)
        XCTAssertTrue(card.waitForExistence(timeout: 3), "played again from Settings")
        shot("tour-again")
    }

    func test4Looks() {
        for t in ["0", "1", "2"] {
            launch(days: [30, 29, 9, 8, 7, 2, 1], read: "0.1=ffffffff;0.2=ffffff;18.23=3f;42.3=ffff", theme: t)
            shot("home-\(t)")
            button("Streak").tap(); pause(2); shot("streak-\(t)")
            app.buttons["Back"].firstMatch.tap(); pause(1.5)
            button("Statistics").tap(); pause(2.5); shot("stats-\(t)")
        }
    }
}
