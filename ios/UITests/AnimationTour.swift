import XCTest

/// Drives the app through every animated interaction while CI records the simulator screen.
/// Each action is followed by "STEP <name> <unix time>" (logged right after the tap or drag
/// happens, since XCUITest can wait a second for the app to go idle before acting), so the video
/// can be cut into frame strips around it.
final class AnimationTour: XCTestCase {

    private var app: XCUIApplication!

    private func step(_ name: String) {
        print(String(format: "STEP %@ %.3f", name, Date().timeIntervalSince1970))
    }

    private func pause(_ s: Double) { Thread.sleep(forTimeInterval: s) }

    private func tap(_ label: String, _ name: String) {
        let b = app.buttons[label].firstMatch
        if b.waitForExistence(timeout: 5) { b.tap(); step(name) } else { XCTFail("no button \(label)") }
    }

    private func drag(_ name: String, from: CGFloat, to: CGFloat, velocity: XCUIGestureVelocity, hold: TimeInterval) {
        let w = app.windows.firstMatch
        w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: from))
            .press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: to)),
                   withVelocity: velocity, thenHoldForDuration: hold)
        step(name) // logged as the finger lifts
    }

    private func sideways(_ name: String, _ from: CGFloat, _ to: CGFloat, velocity: XCUIGestureVelocity, hold: TimeInterval) {
        let w = app.windows.firstMatch
        w.coordinate(withNormalizedOffset: CGVector(dx: from, dy: 0.45))
            .press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: to, dy: 0.45)),
                   withVelocity: velocity, thenHoldForDuration: hold)
        step(name)
    }

    func testTour() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments = ["-bg_style", "0", "-uitest", "YES", "-read_verses", "0.1=ffffffff;0.2=ffffff;42.3=ffff"]
        app.launch()
        pause(4)

        // Magenta flash: CI finds it in the video to line every step up exactly.
        tap("SyncFlash", "sync"); pause(2)

        // Home -> Read: push transition, then the first verse's box/words/buttons intro.
        tap("Read", "tab-read"); pause(2)

        // Swipe verses: a slow drag (page follows the finger), a short slow drag (~17%,
        // Android turns past 12%), then two quick flicks.
        drag("swipe-slow", from: 0.75, to: 0.25, velocity: .slow, hold: 0.1); pause(1.5)
        drag("swipe-short", from: 0.62, to: 0.45, velocity: .slow, hold: 0.2); pause(1.5)
        app.windows.firstMatch.swipeUp(velocity: .fast); step("swipe-fast"); pause(1.2)
        app.windows.firstMatch.swipeDown(velocity: .fast); step("swipe-back"); pause(1.2)

        // Likes: the double-tap heart, then un-liking and liking with the pill.
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.45)).doubleTap(); step("heart"); pause(2)
        app.buttons.matching(NSPredicate(format: "label == 'Unlike'")).allElementsBoundByIndex.first { $0.isHittable }?.tap()
        step("pill-off"); pause(1.5)
        app.buttons.matching(NSPredicate(format: "label == 'Like'")).allElementsBoundByIndex.first { $0.isHittable }?.tap()
        step("pill-on"); pause(1.5)
        app.windows.firstMatch.swipeUp(velocity: .fast); pause(1.2)
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.45)).doubleTap(); pause(1.5)

        // The saved list: opens, a row dims and comes back, a verse opens as a feed, Home steps back.
        tap("Home", "home-before-saved"); pause(2)
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Saved verses'")).firstMatch.tap(); step("saved-open"); pause(2)
        let rowHeart = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Unlike '")).firstMatch
        if rowHeart.waitForExistence(timeout: 4) {
            rowHeart.tap(); step("row-dim"); pause(1.5)
            app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Like '")).firstMatch.tap(); step("row-back"); pause(1.5)
        }
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Genesis' AND NOT (label BEGINSWITH 'Unlike')")).firstMatch.tap()
        step("saved-feed"); pause(2)
        tap("Home", "saved-back"); pause(2)
        tap("Home", "saved-home"); pause(2)
        tap("Read", "read-again"); pause(2)

        // The notes on a verse: open, scroll, close.
        let info = app.buttons.matching(NSPredicate(format: "label == 'Notes'")).allElementsBoundByIndex.first { $0.isHittable } ?? app.buttons["Notes"].firstMatch
        info.tap(); step("notes-open"); pause(1.5)
        let notes = app.descendants(matching: .any)["notes"].firstMatch
        if notes.exists {
            notes.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).press(forDuration: 0.05, thenDragTo: notes.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)), withVelocity: 300, thenHoldForDuration: 0.2)
            step("notes-scroll"); pause(1.5)
        }
        info.tap(); step("notes-close"); pause(1.5)

        // Read -> Shuffle: the feed pushes sideways, the counter stays put.
        tap("Shuffle", "tab-shuffle"); pause(2)

        // Sideways swipes: a slow drag to Go to, a flick back, a short drag that goes back.
        sideways("tab-swipe-slow", 0.9, 0.2, velocity: .slow, hold: 0.1); pause(1.5)
        sideways("tab-swipe-flick", 0.3, 0.75, velocity: .fast, hold: 0); pause(1.5)
        sideways("tab-swipe-short", 0.3, 0.5, velocity: .slow, hold: 0.3); pause(1.5)

        // Shuffle -> Home.
        tap("Home", "tab-home"); pause(2)

        // Swipe up past the bottom of Home into today's verse (opens on release).
        app.windows.firstMatch.swipeUp(velocity: .fast); pause(1)
        drag("pull-daily", from: 0.85, to: 0.2, velocity: .default, hold: 0.3); pause(2)

        // Back down to Home.
        tap("Home", "leave-daily"); pause(2)

        // Settings card grows from the gear; theme switches blur through.
        tap("Settings", "settings-open"); pause(1.5)
        tap("Blur light", "theme-light"); pause(1.5)
        tap("Blur dark", "theme-dark"); pause(1.5)
        tap("Colorful", "theme-colorful"); pause(1.5)
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92)).tap()
        step("settings-close"); pause(1.5)

        // The streak and progress pages (the bars fill as they open).
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Streak'")).firstMatch.tap(); step("streak-open"); pause(2)
        tap("Back", "streak-back"); pause(1.5)
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Progress'")).firstMatch.tap(); step("progress-open"); pause(2.5)
        tap("Back", "progress-back"); pause(1.5)

        // Go to: push, tile cascade, then search results popping in.
        tap("Go to", "tab-goto"); pause(2)
        let field = app.textFields.firstMatch
        if field.waitForExistence(timeout: 3) {
            field.tap()
            field.typeText("love your neighbor"); step("search"); pause(2.5)
        }
        step("end")
    }
}
