import XCTest

/// Swiping sideways between the tabs, back from the left edge, and the settings card's place.
final class SwipeTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
    }

    private func launch(_ extra: [String] = []) {
        app.launchArguments = ["-bg_style", "0", "-uitest", "YES", "-likes", "", "-read_pos", "0", "-read_part", "0"] + extra
        app.launch()
        pause(4)
    }

    private func pause(_ s: Double) { Thread.sleep(forTimeInterval: s) }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }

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

    /// A drag that stops before the finger lifts (so nothing is flicked), or a quick flick.
    private func drag(_ x0: CGFloat, _ x1: CGFloat, y: CGFloat = 0.45, y1: CGFloat? = nil, hold: Double = 0.4) {
        point(x0, y).press(forDuration: 0.02, thenDragTo: point(x1, y1 ?? y), withVelocity: 500, thenHoldForDuration: hold)
        pause(1)
    }

    private func flick(_ dir: Int, y: CGFloat = 0.45) {
        point(dir > 0 ? 0.75 : 0.3, y).press(forDuration: 0.02, thenDragTo: point(dir > 0 ? 0.3 : 0.75, y), withVelocity: 1400, thenHoldForDuration: 0)
        pause(1)
    }

    private func button(_ s: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label CONTAINS %@", s)).firstMatch }

    private var verseRef: String {
        let m = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[1-3]? ?[A-Z ]+ [0-9]+:[0-9]+$"))
        return m.allElementsBoundByIndex.first { $0.frame.midY > 100 && $0.frame.midY < 700 && $0.frame.minX > 0 && $0.frame.minX < 300 }?.label ?? "?"
    }

    /// The tab that's lit, and what's on screen; "2 screens" if an old one was left behind.
    private var place: String {
        let tab = ["Home", "Read", "Shuffle", "Search"].first { app.buttons[$0].firstMatch.isSelected } ?? "none"
        var on: [String] = []
        if app.scrollViews["SearchScreen"].exists { on.append("Books") }
        for t in ["Verse Feed", "Saved verses", "Choose a chapter", "Choose a verse to start scrolling from"] where app.staticTexts[t].exists {
            on.append(t)
        }
        if verseRef != "?" { on.append("feed") }
        if on.first == "Verse Feed" { on.removeAll { $0 == "Saved verses" } } // Home has a row by that name
        if on == ["Verse Feed"] || on == ["Books"] { return tab + (on[0] == "Books" ? ": Books" : "") }
        return tab + ": " + on.joined(separator: "+")
    }

    func test1Tabs() {
        launch()
        XCTAssertEqual(place, "Home")
        drag(0.8, 0.62); XCTAssertEqual(place, "Home", "a short drag goes back"); shot("short")
        flick(1); XCTAssertEqual(place, "Read: feed"); XCTAssertEqual(verseRef, "GENESIS 1:1"); shot("read")
        drag(0.8, 0.62); XCTAssertEqual(place, "Read: feed", "a short drag goes back")
        flick(1); XCTAssertEqual(place, "Shuffle: feed"); let s = verseRef; shot("shuffle")
        flick(1); XCTAssertEqual(place, "Search: Books"); shot("books")
        flick(1); XCTAssertEqual(place, "Search: Books", "the last tab"); shot("books-end")
        flick(-1); XCTAssertEqual(place, "Shuffle: feed"); XCTAssertEqual(verseRef, s, "same verse")
        flick(-1); XCTAssertEqual(place, "Read: feed"); XCTAssertEqual(verseRef, "GENESIS 1:1")
        flick(-1); XCTAssertEqual(place, "Home")
        flick(-1); XCTAssertEqual(place, "Home", "the first tab")
        drag(0.9, 0.3); XCTAssertEqual(place, "Read: feed", "a long slow drag goes")
        // Up and down still turn the pages, slanted too.
        app.windows.firstMatch.swipeUp(velocity: .fast); pause(1); XCTAssertEqual(verseRef, "GENESIS 1:2")
        point(0.6, 0.65).press(forDuration: 0.02, thenDragTo: point(0.35, 0.35), withVelocity: 1400, thenHoldForDuration: 0); pause(1)
        XCTAssertEqual(verseRef, "GENESIS 1:3", "slanted up")
        app.windows.firstMatch.swipeDown(velocity: .fast); pause(1); XCTAssertEqual(verseRef, "GENESIS 1:2")
        drag(0.75, 0.25, y: 0.45, y1: 0.52); XCTAssertEqual(place, "Shuffle: feed", "slanted sideways")
        // Tabs still work, and a double tap still likes.
        app.buttons["Read"].firstMatch.tap(); pause(1.5); XCTAssertEqual(place, "Read: feed")
        point(0.4, 0.45).doubleTap(); pause(1.2)
        XCTAssertGreaterThan(app.buttons.matching(NSPredicate(format: "label == 'Unlike'")).count, 0); shot("liked")
        flick(-1); XCTAssertTrue(button("1 verse").exists, "Home counts it"); shot("home")
    }

    func test2ButtonsAndLists() {
        launch()
        // A swipe that starts on a row changes tab and doesn't open the row.
        let row = button("Saved verses")
        reveal(row)
        let y = row.frame.midY / app.windows.firstMatch.frame.height
        flick(1, y: y); XCTAssertEqual(place, "Read: feed", "a swipe starting on a row"); flick(-1)
        reveal(row); row.tap(); pause(1.5); XCTAssertEqual(place, "Home: Saved verses", "a tap opens it"); app.buttons["Home"].firstMatch.tap(); pause(1.5)
        app.buttons["Search"].firstMatch.tap(); pause(1.5)
        if app.keyboards.count > 0 { app.typeText("\n"); pause(0.8) } // the keyboard comes up by itself here
        point(0.5, 0.7).press(forDuration: 0.02, thenDragTo: point(0.5, 0.55), withVelocity: 300, thenHoldForDuration: 0.4); pause(1.5)
        let job = app.buttons["Job"].firstMatch, at = job.frame.minY
        drag(0.2, 0.36, y: 0.4); XCTAssertEqual(job.frame.minY, at, accuracy: 2, "the list keeps its place"); shot("books-kept")
        flick(-1, y: 0.5); XCTAssertEqual(place, "Shuffle: feed", "a swipe starting on a tile"); flick(1)
        XCTAssertEqual(place, "Search: Books")
        app.buttons["Exodus"].firstMatch.tap(); pause(1.5); XCTAssertEqual(place, "Search: Choose a chapter"); shot("chapters")
        drag(0.01, 0.6); XCTAssertEqual(place, "Search: Books", "from the edge: back")
        app.buttons["Exodus"].firstMatch.tap(); pause(1.5)
        app.buttons["3"].firstMatch.tap(); pause(1.5); XCTAssertEqual(place, "Search: Choose a verse to start scrolling from")
        drag(0.01, 0.6); XCTAssertEqual(place, "Search: Choose a chapter", "from the edge: back")
        flick(-1); XCTAssertEqual(place, "Shuffle: feed", "elsewhere: the tab to the left")
        flick(1)
        let field = app.textFields["SearchField"].firstMatch
        field.tap(); field.typeText("love your neighbor"); pause(2)
        app.typeText("\n"); pause(0.8)
        drag(0.2, 0.36, y: 0.35); shot("search-kept")
        XCTAssertEqual(place, "Search: Books")
        XCTAssertEqual(field.value as? String, "love your neighbor", "the search is kept")
        flick(-1, y: 0.35); XCTAssertEqual(place, "Shuffle: feed", "swiping from a search")
    }

    func test3SavedBack() {
        launch(["-startScreen", "saved"])
        XCTAssertEqual(place, "Home: Saved verses"); shot("saved")
        drag(0.01, 0.2); XCTAssertEqual(place, "Home: Saved verses", "a short edge drag goes back"); shot("saved-short")
        drag(0.01, 0.6); XCTAssertEqual(place, "Home", "from the left edge: home"); shot("saved-edge")
        homeTap("Saved verses"); pause(1.5); XCTAssertEqual(place, "Home: Saved verses")
        point(0.005, 0.5).press(forDuration: 0.02, thenDragTo: point(0.5, 0.5), withVelocity: 1400, thenHoldForDuration: 0); pause(1)
        XCTAssertEqual(place, "Home", "a quick flick from the very edge")
        homeTap("Saved verses"); pause(1.5)
        flick(-1); XCTAssertEqual(place, "Home", "from the middle too")
        homeTap("Saved verses"); pause(1.5)
        button("Genesis 1:9").tap(); pause(2); XCTAssertEqual(place, "Home: feed"); XCTAssertEqual(verseRef, "GENESIS 1:9")
        drag(0.01, 0.2); XCTAssertEqual(verseRef, "GENESIS 1:9", "a short drag stays"); shot("saved-feed-short")
        app.windows.firstMatch.swipeUp(velocity: .fast); pause(1); XCTAssertNotEqual(verseRef, "GENESIS 1:9", "and it still swipes"); XCTAssertNotEqual(verseRef, "?")
        drag(0.01, 0.6); XCTAssertEqual(place, "Home: Saved verses", "from the edge: the list"); shot("saved-list")
        XCTAssertTrue(app.staticTexts["5 verses"].exists)
        button("Genesis 1:9").tap(); pause(2); XCTAssertEqual(verseRef, "GENESIS 1:9", "rows open the right verse"); drag(0.01, 0.6)
        drag(0.01, 0.6); XCTAssertEqual(place, "Home", "and then home")
        flick(1); XCTAssertEqual(place, "Read: feed")
        // Saved is part of Home: a swipe left goes on to Read.
        app.buttons["Home"].firstMatch.tap(); pause(1.5); homeTap("Saved verses"); pause(1.5)
        flick(1); XCTAssertEqual(place, "Read: feed", "left from Saved"); flick(-1); XCTAssertEqual(place, "Home")
    }

    func test4Settings() {
        for t in ["0", "1"] {
            app.terminate()
            app.launchArguments = ["-bg_style", t, "-uitest", "YES", "-likes", ""]
            app.launch(); pause(4)
            app.buttons["Settings"].firstMatch.tap(); pause(1.5); shot("settings-" + t)
            let screen = app.scrollViews["SettingsScreen"].firstMatch
            XCTAssertTrue(screen.exists, "Settings is a screen of its own")
            // One page: scrolling down it passes every section in turn (no pages within it).
            for name in ["Translation", "Theme", "Text", "Daily notification", "Shuffle", "Reading progress", "Tour"] {
                let section = app.settingsSection(name)
                XCTAssertTrue(section.exists, name + " is on the page")
                app.revealInSettings(section); shot("settings-\(t)-" + name)
                XCTAssertTrue(section.frame.minY > 0 && section.frame.minY < app.windows.firstMatch.frame.maxY - 150, name + " scrolled into view")
                XCTAssertTrue(screen.exists, "still on Settings at " + name)
            }
            drag(0.01, 0.6); pause(0.5) // from the edge: back to Home
            XCTAssertEqual(place, "Home", "from Settings: back to Home")
            flick(1); XCTAssertEqual(place, "Read: feed", "swipes as before")
        }
    }

    /// Pictures in the middle of slow drags, taken while the finger is still down.
    func test5MidDrag() {
        func mid(_ name: String, _ x0: CGFloat, _ x1: CGFloat) {
            let done = expectation(description: name)
            var picture: XCUIScreenshot?
            DispatchQueue.global().asyncAfter(deadline: .now() + 2.4) { picture = XCUIScreen.main.screenshot(); done.fulfill() }
            point(x0, 0.45).press(forDuration: 0.02, thenDragTo: point(x1, 0.45), withVelocity: 400, thenHoldForDuration: 4)
            wait(for: [done], timeout: 10)
            if let picture { let a = XCTAttachment(screenshot: picture); a.name = name; a.lifetime = .keepAlways; add(a) }
            pause(1)
        }
        for t in ["0", "1"] {
            app.terminate()
            app.launchArguments = ["-bg_style", t, "-uitest", "YES", "-likes", "", "-read_pos", "0", "-read_part", "0"]
            app.launch(); pause(4)
            mid("mid-\(t)-home-read", 0.9, 0.3); mid("mid-\(t)-read-shuffle", 0.9, 0.3); mid("mid-\(t)-shuffle-books", 0.9, 0.3)
            mid("mid-\(t)-books-end", 0.9, 0.1)
        }
        launch(["-startScreen", "saved"]); mid("mid-saved-home", 0.01, 0.6)
        // Many quick swipes in a row leave nothing behind.
        for _ in 0..<3 {
            for d in [1, 1, 1, -1, -1, -1] {
                point(d > 0 ? 0.75 : 0.3, 0.45).press(forDuration: 0.01, thenDragTo: point(d > 0 ? 0.3 : 0.75, 0.45), withVelocity: 2500, thenHoldForDuration: 0)
            }
        }
        pause(1.5); XCTAssertEqual(place, "Home", "ends where it began"); shot("after-many")
    }
}
