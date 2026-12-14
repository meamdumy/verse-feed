import SwiftUI
import UIKit

// What slides sideways: the screens, the verse counter, the bar over the active tab, and the fade behind
// the status bar. All of it is moved by UIKit, straight on its layers. SwiftUI laying out two whole
// screens again for every step of a swipe took too long for 120 Hz.

/// The things a swipe moves, found by AppState.placeStrip.
final class Strip {
    var x: CGFloat = 0 // how far the current screen is from its place
    weak var screens: StripController?
    weak var fade: UIView?
    weak var indicator: IndicatorView?
    private var counters: [UUID: WeakView] = [:]

    private struct WeakView { weak var view: UIView? }

    func setCounter(_ id: UUID, _ v: UIView) {
        counters = counters.filter { $0.value.view != nil }
        counters[id] = WeakView(view: v)
    }

    func counter(_ id: UUID) -> UIView? { counters[id]?.view }
}

extension AppState {
    /// Puts everything where the swipe has got to (or in its place, when there is none).
    func placeStrip() {
        let w = UIScreen.main.bounds.width, x = strip.x, p = w > 0 ? min(1, abs(x) / w) : 0
        let other = beside, between = screen.isFeed && other?.screen.isFeed == true
        if swipe != nil { strip.screens?.place(screenID, x, other?.id, x + side * w) }
        let here: CGFloat = screen.isFeed ? 0 : 1
        let there: CGFloat = other.map { $0.screen.isFeed ? 0 : 1 } ?? here
        if swipe != nil { strip.fade?.alpha = here * (1 - p) + there * p }
        let tab = CGFloat(screen.tab), otherTab = other.map { CGFloat($0.screen.tab) } ?? tab
        if swipe != nil { strip.indicator?.place(tab + (otherTab - tab) * p) }
        // Between two feeds the counter stays put and changes halfway; otherwise it goes with its feed.
        if let c = strip.counter(screenID) {
            c.transform = between ? .identity : CGAffineTransform(translationX: x, y: 0)
            c.alpha = between && p > 0.5 ? 0 : 1
        }
        if let other, let c = strip.counter(other.id) {
            c.transform = between ? .identity : CGAffineTransform(translationX: x + side * w, y: 0)
            c.alpha = between && p <= 0.5 ? 0 : 1
        }
    }
}

// MARK: - Screens

/// One screen's content.
private struct ScreenContent: View {
    let app: AppState
    let layer: ScreenLayer
    let bible: Bible

    var body: some View {
        switch layer.screen {
        case .home:
            HomeScreen(likes: app.likes, bible: bible)
        case .feed(let mode, let start):
            FeedScreen(app: app, bible: bible, mode: mode, start: start, layer: layer.id)
        case .books:
            SearchScreen(bible: bible)
        case .chapters(let b):
            ChaptersScreen(bible: bible, book: b)
        case .verses(let b, let c):
            VersesScreen(bible: bible, book: b, chapter: c)
        case .saved:
            SavedScreen(likes: app.likes, bible: bible)
        case .streak:
            StreakScreen(tracker: app.tracker)
        case .stats:
            StatsScreen(tracker: app.tracker, bible: bible)
        case .testament(let t):
            TestamentScreen(tracker: app.tracker, bible: bible, which: t)
        case .notes:
            NotesScreen(app: app, bible: bible)
        case .topics:
            TopicsScreen(bible: bible)
        case .settings(let page):
            SettingsScreen(page: page)
        }
    }
}

/// The current screen and, while one slides in or out, the one beside it.
struct ScreensView: UIViewControllerRepresentable {
    let app: AppState
    let bible: Bible
    let current: UUID // here so SwiftUI knows when there's something to update
    let beside: UUID?

    func makeUIViewController(context: Context) -> StripController {
        let c = StripController(app: app)
        app.strip.screens = c
        return c
    }

    func updateUIViewController(_ c: StripController, context: Context) {
        c.bible = bible
        c.sync(animated: context.transaction.animation != nil && !context.transaction.disablesAnimations)
    }
}

final class StripController: UIViewController {
    private let app: AppState
    var bible: Bible?
    private var kids: [UUID: UIViewController] = [:]
    private var current: UUID?
    private var leaving: UUID? // a screen sliding out after a tap
    private var slide: UIViewPropertyAnimator?

    init(app: AppState) {
        self.app = app
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
    }

    private var width: CGFloat { UIScreen.main.bounds.width }

    /// Brings the screens in line with the app's state.
    func sync(animated: Bool) {
        if let b = app.beside { add(b, at: app.strip.x + app.side * width) }
        if current != app.screenID {
            let old = current
            current = app.screenID
            add(ScreenLayer(id: app.screenID, screen: app.screen), at: app.strip.x)
            if let old, old != app.beside?.id {
                if animated { slideOver(from: old) } else { finish(); remove(old) }
            }
        }
        for id in kids.keys where id != current && id != app.beside?.id && id != leaving { remove(id) }
    }

    private func add(_ l: ScreenLayer, at x: CGFloat) {
        guard kids[l.id] == nil, let bible else { return }
        let h = UIHostingController(rootView: ScreenContent(app: app, layer: l, bible: bible).environmentObject(app))
        // A feed doesn't make room for the keyboard (only the note card above it uses one): otherwise the
        // whole feed is laid out again on every frame of the keyboard coming up and going down.
        if l.screen.isFeed { h.safeAreaRegions = .container }
        h.view.backgroundColor = .clear
        addChild(h)
        h.view.frame = view.bounds
        h.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        h.view.transform = CGAffineTransform(translationX: x, y: 0)
        view.addSubview(h.view)
        h.didMove(toParent: self)
        kids[l.id] = h
    }

    private func remove(_ id: UUID) {
        guard let h = kids.removeValue(forKey: id) else { return }
        h.willMove(toParent: nil)
        h.view.removeFromSuperview()
        h.removeFromParent()
    }

    /// The new screen slides fully in from its side while the old one slides fully out the other, in step.
    private func slideOver(from old: UUID) {
        guard let a = kids[old]?.view, let b = current.flatMap({ kids[$0] })?.view else { return }
        if let running = slide { // the old screen was still arriving: from where it has got to
            let t = a.layer.presentation()?.affineTransform() ?? .identity
            running.stopAnimation(true)
            slide = nil
            a.transform = t
            if let l = leaving { remove(l) }
        }
        let s = UIScreen.main.bounds.size
        let d: CGVector
        switch app.pushEdge {
        case .trailing: d = CGVector(dx: s.width, dy: 0)
        case .leading: d = CGVector(dx: -s.width, dy: 0)
        case .bottom: d = CGVector(dx: 0, dy: s.height)
        case .top: d = CGVector(dx: 0, dy: -s.height)
        }
        leaving = old
        b.transform = CGAffineTransform(translationX: d.dx, y: d.dy)
        let run = UIViewPropertyAnimator(duration: 0.3, controlPoint1: CGPoint(x: 0.2, y: 0), controlPoint2: CGPoint(x: 0, y: 1)) {
            b.transform = .identity
            a.transform = CGAffineTransform(translationX: -d.dx, y: -d.dy)
        }
        run.addCompletion { [weak self] _ in
            guard let self, self.slide === run else { return }
            self.slide = nil
            self.remove(old)
            self.leaving = nil
        }
        slide = run
        run.startAnimation()
    }

    /// Anything sliding after a tap goes straight to where it was going.
    func finish() {
        slide?.stopAnimation(true)
        slide = nil
        if let l = leaving { remove(l) }
        leaving = nil
        current.flatMap { kids[$0] }?.view.transform = .identity
    }

    func place(_ a: UUID, _ x: CGFloat, _ b: UUID?, _ y: CGFloat) {
        kids[a]?.view.transform = CGAffineTransform(translationX: x, y: 0)
        if let b { kids[b]?.view.transform = CGAffineTransform(translationX: y, y: 0) }
    }
}

// MARK: - Verse counter

/// The feed's verse counter sits outside the sliding screens: between two feeds it stays put, and
/// otherwise it slides along with its feed.
struct CounterLayer: View {
    @EnvironmentObject var app: AppState
    let bible: Bible

    private struct Item: Identifiable {
        let id: UUID
        let verse: Int
    }

    private var items: [Item] {
        var out: [Item] = []
        if app.screen.isFeed, let v = app.counterVerse { out.append(Item(id: app.screenID, verse: v)) }
        if let b = app.beside, b.screen.isFeed, let v = app.besideCounter { out.append(Item(id: b.id, verse: v)) }
        return out
    }

    var body: some View {
        ZStack {
            ForEach(items) { i in
                CounterHost(app: app, id: i.id,
                            content: VerseCounter(bible: bible, verseIndex: i.verse, colors: app.feed, light: app.theme.isLight))
                    .ignoresSafeArea()
                    .transition(app.counterStays ? .identity : .strip(from: app.pushEdge))
            }
        }
        .allowsHitTesting(false)
    }
}

private struct CounterHost: UIViewControllerRepresentable {
    let app: AppState
    let id: UUID
    let content: VerseCounter

    func makeUIViewController(context: Context) -> Box {
        let b = Box(rootView: wrapped)
        app.strip.setCounter(id, b.host.view)
        app.placeStrip()
        return b
    }

    func updateUIViewController(_ b: Box, context: Context) { b.host.rootView = wrapped }

    private var wrapped: AnyView {
        AnyView(VStack {
            content.padding(.top, 6)
            Spacer()
        }
        .frame(maxWidth: .infinity))
    }

    /// SwiftUI places this controller's view; the swipe moves the one inside.
    final class Box: UIViewController {
        let host: UIHostingController<AnyView>

        init(rootView: AnyView) {
            host = UIHostingController(rootView: rootView)
            super.init(nibName: nil, bundle: nil)
            view.backgroundColor = .clear
            view.isUserInteractionEnabled = false
            host.view.backgroundColor = .clear
            addChild(host)
            host.view.frame = view.bounds
            host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            view.addSubview(host.view)
            host.didMove(toParent: self)
        }

        required init?(coder: NSCoder) { fatalError("not used") }
    }
}

// MARK: - The bar over the active tab

/// Glides to the active tab after a tap, and follows a swipe.
struct TabIndicator: UIViewRepresentable {
    let app: AppState
    let active: Int

    func makeUIView(context: Context) -> IndicatorView {
        let v = IndicatorView()
        v.place(CGFloat(active))
        app.strip.indicator = v
        return v
    }

    func updateUIView(_ v: IndicatorView, context: Context) {
        guard app.swipe == nil, v.position != CGFloat(active) else { return }
        UIView.animate(withDuration: 0.42, delay: 0, usingSpringWithDamping: 0.68, initialSpringVelocity: 0,
                       options: [.beginFromCurrentState, .allowUserInteraction]) { v.place(CGFloat(active)) }
    }
}

final class IndicatorView: UIView {
    private let bar = UIView()
    private let glow = CAGradientLayer()
    private(set) var position: CGFloat = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        bar.bounds = CGRect(x: 0, y: 0, width: 32, height: 4)
        bar.layer.cornerRadius = 2
        bar.clipsToBounds = true
        glow.frame = bar.bounds
        glow.colors = [UIColor(red: 0x37 / 255, green: 0x30 / 255, blue: 0xA3 / 255, alpha: 1).cgColor,
                       UIColor(red: 0x7C / 255, green: 0x3A / 255, blue: 0xED / 255, alpha: 1).cgColor]
        glow.startPoint = CGPoint(x: 0, y: 0)
        glow.endPoint = CGPoint(x: 1, y: 1)
        bar.layer.addSublayer(glow)
        addSubview(bar)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        place(position)
    }

    /// `tab` = 0 to 3, or in between.
    func place(_ tab: CGFloat) {
        position = tab
        bar.center = CGPoint(x: bounds.width / 4 * (tab + 0.5), y: 2)
    }
}

// MARK: - The fade behind the status bar

/// Stays where it is and fades away toward a feed (feeds fade by themselves): sliding along, its edge
/// would show.
struct StatusFade: UIViewRepresentable {
    let app: AppState
    let light: Bool
    let shown: Bool

    func makeUIView(context: Context) -> FadeView {
        let v = FadeView()
        v.light = light
        v.alpha = shown ? 1 : 0
        app.strip.fade = v
        return v
    }

    func updateUIView(_ v: FadeView, context: Context) {
        v.light = light
        guard app.swipe == nil, v.alpha != (shown ? 1 : 0) else { return }
        UIView.animate(withDuration: 0.3, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) { v.alpha = shown ? 1 : 0 }
    }
}

final class FadeView: UIView {
    private let fade = CAGradientLayer()
    var light = false {
        didSet { if light != oldValue { paint() } }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        layer.addSublayer(fade)
        paint()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    private func paint() {
        let top = light ? UIColor(red: 0.957, green: 0.961, blue: 0.969, alpha: 0.9) : UIColor(red: 0.043, green: 0.043, blue: 0.055, alpha: 0.8)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fade.colors = [top.cgColor, top.withAlphaComponent(0).cgColor]
        CATransaction.commit()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        fade.frame = CGRect(x: 0, y: 0, width: bounds.width, height: (window?.safeAreaInsets.top ?? safeAreaInsets.top) + 14)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        setNeedsLayout()
    }
}
