import XCTest

/// Likes, the saved list, export and import, driven in the simulator. Screenshots are attached so CI
/// can save them.
final class LikesTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
    }

    private func launch(_ extra: [String] = [], clear: Bool = true) {
        app.launchArguments = ["-bg_style", "0", "-uitest", "YES"] + (clear ? ["-likes", "", "-read_pos", "0"] : []) + extra
        app.launch()
        Thread.sleep(forTimeInterval: 4)
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func pause(_ s: Double) { Thread.sleep(forTimeInterval: s) }
    private func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }
    private func button(containing s: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", s)).firstMatch
    }
    private var liked: Int { app.buttons.matching(NSPredicate(format: "label == %@", "Unlike")).count }

    func test1SelfTest() {
        launch()
        XCTAssertTrue(app.staticTexts["selftest ok"].waitForExistence(timeout: 8),
                      "self-test: " + (app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'selftest'")).firstMatch.label))
    }

    func test2DoubleTapAndPill() {
        launch()
        XCTAssertTrue(button(containing: "Saved verses").exists, "Saved verses on Home")
        XCTAssertFalse(button(containing: "Browse").exists, "Browse is gone")
        app.buttons["Read"].firstMatch.tap(); pause(2)
        XCTAssertEqual(liked, 0)
        point(0.4, 0.45).tap(); pause(1)
        XCTAssertEqual(liked, 0, "one tap does nothing")
        point(0.4, 0.45).doubleTap()
        pause(0.2); shot("heart")
        pause(1.2)
        XCTAssertEqual(liked, 1, "double tap likes")
        shot("liked")
        point(0.4, 0.45).doubleTap(); pause(1.2)
        XCTAssertEqual(liked, 1, "double tap keeps it liked")
        app.windows.firstMatch.swipeUp(velocity: .fast); pause(1.2)
        app.windows.firstMatch.swipeUp(velocity: .fast); pause(1.2)
        app.windows.firstMatch.swipeUp(velocity: .fast); pause(1.2)
        XCTAssertEqual(liked, 0, "swiping never likes")
        let like = app.buttons.matching(NSPredicate(format: "label == 'Like'")).allElementsBoundByIndex.first { $0.isHittable }
        XCTAssertNotNil(like)
        like?.tap(); pause(1)
        XCTAssertEqual(liked, 1, "pill likes")
        let unlike = app.buttons.matching(NSPredicate(format: "label == 'Unlike'")).allElementsBoundByIndex.first { $0.isHittable }
        unlike?.tap(); pause(1)
        XCTAssertEqual(liked, 0, "pill un-likes")
        point(0.4, 0.45).doubleTap(); pause(0.1)
        app.windows.firstMatch.swipeUp(velocity: .fast); pause(0.3); shot("heart-then-swipe"); pause(1)
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        shot("home")
        XCTAssertTrue(button(containing: "2 verses").exists, "Home counts them")
    }

    func test3SavedList() {
        launch(["-startScreen", "saved"])
        pause(1); shot("saved")
        XCTAssertTrue(app.staticTexts["5 verses"].exists, "count")
        XCTAssertTrue(app.buttons["Export"].exists && app.buttons["Import"].exists)
        let heart = app.buttons["Unlike Genesis 1:2"].firstMatch
        XCTAssertTrue(heart.exists)
        heart.tap(); pause(0.8); shot("saved-dim")
        XCTAssertTrue(app.buttons["Like Genesis 1:2"].firstMatch.exists, "un-liked in place")
        app.buttons["Like Genesis 1:2"].firstMatch.tap(); pause(0.8)
        XCTAssertTrue(app.buttons["Unlike Genesis 1:2"].firstMatch.exists, "liked again")
        button(containing: "Genesis 1:9").tap(); pause(2); shot("saved-feed")
        XCTAssertTrue(button(containing: "Read in context").exists, "opens a feed of saved verses")
        app.windows.firstMatch.swipeUp(velocity: .fast); pause(1.2); shot("saved-feed-2")
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        XCTAssertTrue(app.staticTexts["Saved verses"].exists, "Home steps back to the list"); shot("saved-back")
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        XCTAssertTrue(app.staticTexts["Verse Feed"].exists, "and then Home")
    }

    func test4ExportAndImportSheets() {
        launch(["-startScreen", "saved"])
        app.buttons["Export"].firstMatch.tap(); pause(15); shot("export")
        let save = app.buttons.matching(NSPredicate(format: "label IN {'Move','Save'}")).firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 20), "export sheet offers Save")
        shot("export-ready")
        if save.isEnabled { save.tap(); pause(1.2); shot("exported"); pause(2) }
        else if app.buttons["Cancel"].exists { app.buttons["Cancel"].firstMatch.tap(); pause(2) }
        app.buttons["Import"].firstMatch.tap(); pause(4); shot("import")
        if app.buttons["Cancel"].exists { app.buttons["Cancel"].firstMatch.tap(); pause(2) }
        shot("after-sheets")
        XCTAssertEqual(app.state, .runningForeground)
    }

    func test5EmptyAndThemes() {
        launch(["-startScreen", "saved-empty"])
        shot("saved-empty")
        XCTAssertTrue(app.staticTexts["No saved verses yet"].exists)
        for (n, t) in [("light", "1"), ("dark", "2")] {
            app.terminate()
            app.launchArguments = ["-bg_style", t, "-uitest", "YES", "-likes", "", "-startScreen", "read"]
            app.launch(); pause(5)
            point(0.4, 0.45).doubleTap(); pause(0.2); shot("heart-" + n); pause(1)
            app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
                .press(forDuration: 0.05, thenDragTo: point(0.5, 0.75), withVelocity: .slow, thenHoldForDuration: 0.1)
            pause(1)
        }
    }

    /// Shuffle: random without likes, led by the likes with 20+ points, keeps its place, Read in context.
    func test7Algorithm() {
        launch(["-translation", "0", "-shuffle_feed", "", "-shuffle_pos", "0"])
        let test = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'algorithm ' AND label != 'algorithm '")).firstMatch
        XCTAssertTrue(test.waitForExistence(timeout: 120), "self-test finished")
        XCTAssertEqual(test.label, "algorithm ok")
    }

    private var verseRef: String {
        let m = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[1-3]? ?[A-Z ]+ [0-9]+:[0-9]+$"))
        return m.allElementsBoundByIndex.first { $0.isHittable || $0.frame.midY > 100 && $0.frame.midY < 700 }?.label ?? "?"
    }

    func test8ShuffleFollowsLikes() {
        // Eight sayings of Jesus about the kingdom of God (Matthew 13): over 20 points.
        let ids = [24, 31, 33, 44, 45, 47, 52, 11].map { (39 << 16) | (13 << 8) | $0 }
        let likes = ids.enumerated().map { "\($0.element)=\(1_700_000_000_000 + $0.offset)" }.joined(separator: ";")
        app.launchArguments = ["-bg_style", "0", "-uitest", "YES", "-translation", "0", "-likes", likes]
        app.launch(); pause(5)
        app.buttons["Shuffle"].firstMatch.tap(); pause(2)
        var refs: [String] = []
        for _ in 0..<16 {
            app.windows.firstMatch.swipeUp(velocity: .fast); pause(0.9)
            refs.append(verseRef)
        }
        shot("shuffle-liked")
        print("ALGORITHM refs " + refs.joined(separator: " | "))
        let gospels = refs.filter { r in ["MATTHEW", "MARK", "LUKE", "JOHN", "ACTS", "REVELATION"].contains { r.hasPrefix($0) } }.count
        XCTAssertGreaterThan(gospels, 9, refs.joined(separator: " | "))
        XCTAssertLessThan(gospels, 17)
        let here = verseRef
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        app.buttons["Shuffle"].firstMatch.tap(); pause(2)
        XCTAssertEqual(verseRef, here, "keeps its place")
        let context = app.buttons.matching(NSPredicate(format: "label == 'Read in context'")).allElementsBoundByIndex.first { $0.isHittable }
        XCTAssertNotNil(context, "Read in context is there")
        context?.tap(); pause(2); shot("context")
        XCTAssertEqual(verseRef, here, "opens the verse in Read")
        XCTAssertFalse(button(containing: "Read in context").exists)
        app.buttons["Shuffle"].firstMatch.tap(); pause(2)
        XCTAssertEqual(verseRef, here, "Shuffle is where it was")
        for _ in 0..<4 where verseRef == here { app.windows.firstMatch.swipeDown(velocity: .fast); pause(1.2) } // a long verse has more than one page
        XCTAssertNotEqual(verseRef, here, "swiping back works")
        point(0.4, 0.45).doubleTap(); pause(1.2)
        XCTAssertGreaterThan(liked, 0, "double tap likes in Shuffle"); shot("shuffle-like")
        // A new launch: the same place.
        app.terminate(); app.launch(); pause(5)
        let again = verseRefAfterShuffle()
        XCTAssertFalse(again == "?", "Shuffle opens after a restart")
    }

    /// Shuffle saved by 1.1 (a seed and a place in the random order) carries on where it was.
    func test9UpgradeAndTranslation() {
        func open(_ pos: Int) -> String {
            app.terminate()
            app.launchArguments = ["-bg_style", "0", "-uitest", "YES", "-translation", "0", "-likes", "", "-shuffle_seed", "987654321",
                                   "-shuffle_feed", "", "-shuffle_pos", String(pos), "-shuffle_part", "0"]
            app.launch(); pause(5)
            return verseRefAfterShuffle()
        }
        let at29 = open(29), at31 = open(31), at30 = open(30)
        XCTAssertNotEqual(at30, at29)
        var back = at30
        for _ in 0..<4 where back == at30 { app.windows.firstMatch.swipeDown(velocity: .fast); pause(1); back = verseRef }
        XCTAssertEqual(back, at29, "swiping back shows what 1.1 showed")
        var on = back
        for _ in 0..<8 where on != at31 { app.windows.firstMatch.swipeUp(velocity: .fast); pause(1); on = verseRef }
        XCTAssertEqual(on, at31, "and on is the same random order")
        // The other translation shows the same verse.
        app.terminate()
        app.launchArguments = ["-bg_style", "0", "-uitest", "YES", "-likes", ""]
        app.launch(); pause(5)
        let here = verseRefAfterShuffle()
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        app.buttons["Settings"].firstMatch.tap(); pause(1.5)
        app.settingsSection("Translation").buttons["BSB"].firstMatch.tap(); pause(4); shot("bsb")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Berean Standard Bible'")).firstMatch.exists)
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        XCTAssertEqual(verseRefAfterShuffle(), here, "same verse in the other translation"); shot("shuffle-bsb")
        app.windows.firstMatch.swipeUp(velocity: .fast); pause(1.2)
        XCTAssertFalse(verseRef == "?")
    }

    private func verseRefAfterShuffle() -> String {
        app.buttons["Shuffle"].firstMatch.tap(); pause(2)
        return verseRef
    }

    /// Settings: the algorithm turned off and on, and cleared. The saved verses stay.
    func testAlgorithmSettings() {
        let ids = [24, 31, 33, 44, 45, 47, 52, 11].map { (39 << 16) | (13 << 8) | $0 }
        let likes = ids.enumerated().map { "\($0.element)=\(1_700_000_000_000 + $0.offset)" }.joined(separator: ";")
        app.launchArguments = ["-bg_style", "0", "-uitest", "YES", "-translation", "0", "-likes", likes]
        app.launch(); pause(5)
        func text(_ s: String) -> Bool { app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", s)).firstMatch.waitForExistence(timeout: 3) }
        func gospels(_ n: Int) -> Int {
            app.buttons["Shuffle"].firstMatch.tap(); pause(2)
            var hits = 0
            for _ in 0..<n {
                app.windows.firstMatch.swipeUp(velocity: .fast); pause(0.9)
                if ["MATTHEW", "MARK", "LUKE", "JOHN"].contains(where: { verseRef.hasPrefix($0) }) { hits += 1 }
            }
            app.buttons["Home"].firstMatch.tap(); pause(1.5)
            return hits
        }
        let shuffle = app.settingsSection("Shuffle")
        func shufflePage() { // Settings, down to its Shuffle section
            app.buttons["Settings"].firstMatch.tap(); pause(1.5)
            app.revealInSettings(shuffle.buttons["Clear algorithm"].firstMatch); pause(0.5)
        }
        shufflePage(); shot("algorithm-on")
        XCTAssertTrue(text("Shuffle follows your likes"))
        shuffle.buttons["Off"].firstMatch.tap(); pause(1); shot("algorithm-off")
        XCTAssertTrue(text("Shuffle is completely random"))
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        shot("algorithm-home-off") // Home no longer has the Shuffle line (Topics took its place)
        XCTAssertLessThan(gospels(10), 7, "random")
        shufflePage()
        shuffle.buttons["On"].firstMatch.tap(); pause(1)
        XCTAssertTrue(text("Shuffle follows your likes"))
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        XCTAssertGreaterThan(gospels(10), 5, "on again")
        shufflePage()
        // Tap, then slide the knob all the way right and all the way back.
        func slide(_ from: CGFloat, _ to: CGFloat) {
            let b = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Slide'")).firstMatch
            b.coordinate(withNormalizedOffset: CGVector(dx: from, dy: 0.5))
                .press(forDuration: 0.05, thenDragTo: b.coordinate(withNormalizedOffset: CGVector(dx: to, dy: 0.5)),
                       withVelocity: 600, thenHoldForDuration: 0.1)
            pause(0.8)
        }
        app.buttons["Clear algorithm"].firstMatch.tap(); pause(1)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Slide right'")).firstMatch.exists, "asks"); shot("algorithm-ask")
        XCTAssertTrue(text("Shuffle follows your likes"))
        pause(5.5)
        XCTAssertTrue(app.buttons["Clear algorithm"].exists, "forgets the question")
        app.buttons["Clear algorithm"].firstMatch.tap(); pause(0.6)
        slide(0.08, 0.99)
        slide(0.92, 0.01); shot("algorithm-cleared")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Cleared'")).firstMatch.exists)
        app.buttons["Home"].firstMatch.tap(); pause(1.5)
        XCTAssertTrue(button(containing: "8 verses").exists, "saved verses stay")
        XCTAssertLessThan(gospels(10), 7, "random again")
        // New likes teach it again: one chapter of Psalms (119, by a psalmist, about God's Word).
        app.terminate()
        let now = Int64(Date().timeIntervalSince1970 * 1000) + 1000
        let psalm = (1...8).map { "\((18 << 16) | (119 << 8) | ($0 * 11))=\(now + Int64($0))" }.joined(separator: ";")
        app.launchArguments = ["-bg_style", "0", "-uitest", "YES", "-translation", "0", "-likes", psalm]
        app.launch(); pause(5)
        app.buttons["Shuffle"].firstMatch.tap(); pause(2)
        var psalms = 0
        for _ in 0..<10 {
            app.windows.firstMatch.swipeUp(velocity: .fast); pause(0.9)
            if verseRef.hasPrefix("PSALM") { psalms += 1 }
        }
        XCTAssertGreaterThan(psalms, 2, "learns again from new likes"); shot("algorithm-again")
    }

    func test6BarBlur() {
        for (n, t) in [("color", "0"), ("light", "1"), ("dark", "2")] {
            app.launchArguments = ["-bg_style", t, "-uitest", "YES", "-startScreen", "books"]
            app.launch(); pause(5)
            app.windows.firstMatch.swipeUp(velocity: .slow); pause(1.5)
            shot("bar-" + n)
            app.terminate()
        }
    }
}
