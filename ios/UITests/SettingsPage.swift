import XCTest

/// Settings is one page that scrolls, in sections: Translation, Theme, Text, Daily notification,
/// Shuffle, Reading progress and the tour.
extension XCUIApplication {
    /// One section of the Settings page, by its name.
    func settingsSection(_ name: String) -> XCUIElement {
        otherElements["Settings section " + name].firstMatch
    }

    /// Scrolls Settings until the element is on screen, clear of the top and of the bottom bar.
    func revealInSettings(_ e: XCUIElement) {
        let page = scrollViews["SettingsScreen"].firstMatch
        let bottom = windows.firstMatch.frame.maxY - 150
        for _ in 0..<10 {
            if e.exists, e.frame.minY > 90, e.frame.maxY < bottom { return }
            if e.exists, e.frame.minY <= 90 {
                page.swipeDown(velocity: .slow)
            } else {
                page.swipeUp(velocity: .slow)
            }
            Thread.sleep(forTimeInterval: 0.8)
        }
    }
}
