import SwiftUI
import UIKit

// Swiping sideways between the tabs. The next screen is built when the swipe starts, beside the one
// on screen, and both follow the finger like pages on a strip; letting go early puts everything back.

/// A screen and its identity, so the same screen can move from "beside" to "current" untouched.
struct ScreenLayer: Identifiable {
    let id: UUID
    let screen: Screen
}

/// Everything about the swipe under way that nothing draws from.
struct SwipeInfo {
    let dir: CGFloat // 1 = toward the next tab
    let real: Bool // false at the ends, where there is nothing to swipe to
    var committed = false
    var returnTo: Screen? // where Books' back arrow goes, if this opens Books
    let savedTop: Int?
    let savedOrder: [Int]
    let startedReading: Bool
}

extension AppState {
    static let swipeDistance: CGFloat = 0.3 // of the width, when let go without a flick
    static let swipeFling: CGFloat = 250 // points per second

    private var width: CGFloat { UIScreen.main.bounds.width }

    /// Where a swipe leads: a tab over, or a step back from the saved verses (there's no tab to their
    /// left) and, from the screen's left edge, wherever there's a back arrow.
    private func target(dir: Int, edge: Bool) -> Screen? {
        if dir < 0 {
            switch screen {
            case .saved, .streak, .stats, .notes, .topics: return .home
            case .settings(let p): return p.isEmpty ? .home : .settings("")
            case .testament: return .stats
            case .feed(let m, _) where m.isList: return m.listPage
            case .feed(.linked, _):
                let m = FeedMode.linkedFrom
                return m.isList && order(m).isEmpty ? m.listPage : .feed(m, -1)
            case .chapters where edge: return .books
            case .verses(let b, _) where edge:
                return bible?.chapterCount(b) == 1 ? .books : .chapters(b)
            default: break
            }
        }
        let tab = screen.tab + dir
        return (0..<4).contains(tab) ? tabScreen(tab) : nil
    }

    func beginSwipe(dir: Int, edge: Bool) {
        finishSwipe()
        guard bible != nil else { return }
        strip.screens?.finish()
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        let to = target(dir: dir, edge: edge)
        var info = SwipeInfo(dir: CGFloat(dir), real: to != nil, savedTop: savedTop, savedOrder: savedOrder,
                             startedReading: defaults.object(forKey: "read_pos") != nil)
        if to == .books, screen.tab != 3 { info.returnTo = booksReturn }
        swipe = info
        guard let to else { return }
        backdrop.hold()
        side = CGFloat(dir)
        besideCounter = nil
        besideFeed = nil
        beside = ScreenLayer(id: UUID(), screen: to)
    }

    func moveSwipe(_ dx: CGFloat) {
        guard let s = swipe, swipeLink == nil else { return }
        let w = width, d = s.dir > 0 ? min(0, dx) : max(0, dx)
        if s.real {
            placeSwipe(max(-w, min(w, d)))
        } else { // rubber band: pulls less and less
            placeSwipe((d < 0 ? -1 : 1) * w * 0.22 * (1 - 1 / (1 + abs(d) / w * 1.6)))
        }
    }

    private func placeSwipe(_ x: CGFloat) {
        strip.x = x
        placeStrip()
        guard let s = swipe, s.real else { return }
        let p = Double(min(1, abs(x) / width)), there = s.committed ? 1 - p : p
        besideFeed?.arrive(there)
        backdrop.drag(there)
    }

    func endSwipe(velocity vx: CGFloat, canceled: Bool) {
        guard let s = swipe, swipeLink == nil else { return }
        let w = width, p = abs(strip.x) / w
        var go = p > AppState.swipeDistance
        var speed: CGFloat = 0
        if abs(vx) > AppState.swipeFling { // a flick onward, or back again
            go = (vx < 0) == (s.dir > 0) && p > 0
            speed = abs(vx)
        }
        if go, s.real, !canceled, let next = beside {
            // The two change places where they are; what's left is for both to slide the rest of the way.
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            swipe?.committed = true
            if let r = s.returnTo { browseReturn = r }
            let old = ScreenLayer(id: screenID, screen: screen)
            let counter = counterVerse
            screen = next.screen
            screenID = next.id
            counterVerse = besideCounter
            // The feed was only peeked at until now: from here its verse counts as read.
            if next.screen.isFeed, let v = besideCounter, let bible { tracker.mark(bible, v) }
            beside = old
            besideCounter = counter
            side = -s.dir
            strip.x += s.dir * w
            placeStrip()
        }
        let dist = abs(strip.x), committed = swipe?.committed == true
        let t = speed > 0 && committed ? 3 * Double(dist / speed) : 0.16 + 0.12 * Double(dist / w)
        settleSwipe(max(0.13, min(0.28, t)))
    }

    private func settleSwipe(_ seconds: Double) {
        swipeFrom = strip.x
        swipeStart = CACurrentMediaTime()
        swipeSeconds = UIAccessibility.isReduceMotionEnabled ? 0.01 : seconds
        let link = CADisplayLink(target: self, selector: #selector(swipeStep))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 120, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        swipeLink = link
    }

    @objc func swipeStep() {
        let t = min(1, (CACurrentMediaTime() - swipeStart) / swipeSeconds)
        if t >= 1 { swipeDone() } else { placeSwipe(swipeFrom * CGFloat(pow(1 - t, 3))) }
    }

    private func swipeDone() {
        swipeLink?.invalidate()
        swipeLink = nil
        guard let s = swipe else { return }
        placeSwipe(0)
        swipe = nil
        besideFeed = nil
        guard s.real else { return }
        beside = nil
        besideCounter = nil
        if !s.committed {
            savedTop = s.savedTop
            savedOrder = s.savedOrder
            // Looking at Read without going there isn't starting to read.
            if !s.startedReading {
                defaults.removeObject(forKey: "read_pos")
                defaults.removeObject(forKey: "read_part")
            }
        }
        backdrop.release(s.committed)
    }

    /// Ends a swipe at once: to where it was going, or back if the finger was still down.
    func finishSwipe() {
        if swipe != nil { swipeDone() }
    }
}

/// Finds sideways drags anywhere on the screen. One that starts out up or down is left to the feed or
/// list underneath.
struct SwipeCatcher: UIViewRepresentable {
    let app: AppState

    func makeUIView(context: Context) -> CatcherView { CatcherView(app: app) }
    func updateUIView(_ v: CatcherView, context: Context) {}

    final class CatcherView: UIView, UIGestureRecognizerDelegate {
        private let app: AppState
        private let pan = UIPanGestureRecognizer()
        private var start = CGPoint.zero // where the finger came down
        private var origin: CGFloat = 0 // the drag's distance when it was recognized
        private var movedAt: CFTimeInterval = 0
        private static let edge: CGFloat = 28

        init(app: AppState) {
            self.app = app
            super.init(frame: .zero)
            isUserInteractionEnabled = false
            pan.addTarget(self, action: #selector(panned(_:)))
            pan.maximumNumberOfTouches = 1
            pan.delegate = self
        }

        required init?(coder: NSCoder) { fatalError("not used") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            pan.view?.removeGestureRecognizer(pan)
            window?.addGestureRecognizer(pan)
        }

        @objc private func panned(_ g: UIPanGestureRecognizer) {
            let x = g.translation(in: window).x
            switch g.state {
            case .began:
                origin = x
                movedAt = CACurrentMediaTime()
                app.beginSwipe(dir: g.velocity(in: window).x < 0 ? 1 : -1, edge: start.x < CatcherView.edge)
            case .changed:
                movedAt = CACurrentMediaTime()
                app.moveSwipe(x - origin)
            case .ended:
                app.moveSwipe(x - origin)
                // A finger that has come to rest isn't flicking (UIKit still reports its last speed).
                let resting = CACurrentMediaTime() - movedAt > 0.1
                app.endSwipe(velocity: resting ? 0 : g.velocity(in: window).x, canceled: false)
            case .cancelled, .failed:
                app.endSwipe(velocity: 0, canceled: true)
            default:
                break
            }
        }

        func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            if pan.state == .possible { app.finishSwipe() } // anything still sliding goes to where it was going
            if pan.numberOfTouches == 0 { start = touch.location(in: window) }
            var v = touch.view
            while let view = v { // dragging inside the search box moves its cursor
                if view is UITextField, view.isFirstResponder { return false }
                v = view.superview
            }
            return true
        }

        override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
            guard let window, g === pan, app.bible != nil, !app.settingsOpen,
                  window.rootViewController?.presentedViewController == nil,
                  start.y < window.bounds.height - window.safeAreaInsets.bottom - BottomBar.contentInset else { return false }
            let t = pan.translation(in: window), v = pan.velocity(in: window)
            let d = hypot(t.x, t.y) > 4 ? t : v
            return abs(d.x) > 1.3 * abs(d.y)
        }

        /// Lists wait the moment it takes to see whether this is a swipe.
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            other is UIPanGestureRecognizer && other.view is UIScrollView
        }
    }
}
