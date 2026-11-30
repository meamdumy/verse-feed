import SwiftUI
import UIKit

enum FeedMode: Int {
    case read = 0
    case shuffle = 1
    case daily = 2 // today's verse in context: part of Home, keeps its own place
    case saved = 3 // swiping through the liked verses: part of Home

    var posKey: String { ["read_pos", "shuffle_pos", "daily_pos", "saved_pos"][rawValue] }
    var partKey: String { ["read_part", "shuffle_part", "daily_part", "saved_part"][rawValue] }
}

enum Screen: Equatable {
    case home
    case feed(FeedMode, Int) // start index (-1 = where you left off)
    case books
    case chapters(Int)
    case verses(Int, Int)
    case saved // the list of liked verses (part of Home)

    var isFeed: Bool {
        if case .feed = self { return true }
        return false
    }

    /// Which bottom-bar tab this screen belongs to.
    var tab: Int {
        switch self {
        case .home, .saved: return 0
        case .feed(let m, _): return m == .read ? 1 : m == .shuffle ? 2 : 0
        case .books, .chapters, .verses: return 3
        }
    }
}

/// App-wide state: navigation, the loaded Bible, settings, and saved positions.
final class AppState: ObservableObject {
    @Published var bible: Bible?
    @Published var screen: Screen = .home
    @Published var screenID = UUID()
    @Published var pushEdge: Edge = .trailing
    @Published var theme: ThemeStyle
    @Published var translation: Translation
    @Published var settingsOpen = false
    @Published var translationStatus = ""
    @Published var homeScrollToBottom = false
    @Published var homeScrollToTop = 0 // bumped when Home is tapped while already on Home
    @Published var counterVerse: Int? // the feed's "verse x/N"; lives outside the sliding screens
    @Published var toast: String? // a short message above the bottom bar
    private var browseReturn: Screen = .home // where Books' back arrow goes

    let likes = Likes(defaults: .standard)
    var savedOrder: [Int] = [] // the liked verses as indexes into this translation, newest first
    var savedTop: Int? // where the saved list was scrolled to
    private var toastGen = 0

    func savedIndexes(_ b: Bible) -> [Int] { likes.newestFirst.compactMap { Likes.index(b, $0) } }

    func say(_ s: String) {
        toastGen += 1
        let gen = toastGen
        withAnimation(.easeOut(duration: 0.2)) { toast = s }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            if gen == self.toastGen { withAnimation(.easeIn(duration: 0.2)) { self.toast = nil } }
        }
    }

    /// UI-test runs only (launched with `-uitest YES`): a hidden button flashes the screen magenta
    /// so the recorded video can be lined up with the test's steps. Never shown normally.
    let uiTest = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)["uitest"] != nil
    @Published var syncFlash = false

    func flashForSync() {
        syncFlash = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { self.syncFlash = false }
    }

    let backdrop = Backdrop()
    let defaults = UserDefaults.standard
    private var shuffle: (feed: ShuffleFeed, bible: Bible)?
    @Published var algorithmTest = "" // UI tests only
    @Published var algorithmOn = UserDefaults.standard.object(forKey: "algorithm") == nil || UserDefaults.standard.integer(forKey: "algorithm") != 0
    @Published private var algorithmCleared = Int64(UserDefaults.standard.integer(forKey: "algorithm_cleared"))
    private var translationGen = 0

    init() {
        theme = ThemeStyle(rawValue: UserDefaults.standard.integer(forKey: "bg_style")) ?? .colorful
        translation = Translation(rawValue: UserDefaults.standard.integer(forKey: "translation")) ?? .web
        let t = translation
        DispatchQueue.global(qos: .userInitiated).async {
            let b = Bible.load(t)
            DispatchQueue.main.async {
                self.bible = b
                self.translationStatus = b.translation.title
                self.backdrop.animate(to: Palettes.forVerse(self.dailyIndex))
                self.applyLaunchScreen()
                #if DEBUG
                if self.uiTest {
                    DispatchQueue.global().async {
                        let r = Algorithm.selfTest(b)
                        DispatchQueue.main.async { self.algorithmTest = r }
                    }
                }
                #endif
            }
        }
    }

    /// For automated screenshots only: `-startScreen read|shuffle|daily|books|chapters|settings`
    /// passed on launch opens that screen directly. Normal launches never set it.
    private func applyLaunchScreen() {
        guard let s = defaults.volatileDomain(forName: UserDefaults.argumentDomain)["startScreen"] as? String else { return }
        switch s {
        case "read": screen = .feed(.read, 0)
        case "shuffle": screen = .feed(.shuffle, 0)
        case "daily": screen = .feed(.daily, dailyIndex)
        case "books": screen = .books
        case "chapters": screen = .chapters(Bible.psalms)
        case "settings": settingsOpen = true
        case "saved":
            if let b = bible, likes.count == 0 { for i in [0, 1, 8, 26136, 14236] { likes.add(Likes.id(b, i), time: Int64(1_700_000_000_000 + i)) } }
            screen = .saved
        case "saved-empty": screen = .saved
        default: break
        }
        screenID = UUID()
    }

    var ui: UIColors { UIColors.of(theme) }
    var feed: FeedColors { FeedColors.of(theme) }

    // MARK: navigation

    /// Android's screen-change timing.
    static let slide = Animation.timingCurve(0.2, 0, 0, 1, duration: 0.3)

    /// Changes screen with a push: the new screen slides fully in from `edge` while the old one
    /// slides fully out the other side, so the see-through screens never overlap.
    func go(_ s: Screen, from edge: Edge) {
        pushEdge = edge
        DispatchQueue.main.async {
            withAnimation(AppState.slide) {
                self.screen = s
                self.screenID = UUID()
                // Leaving the feed: the verse counter slides out with it.
                if !s.isFeed { self.counterVerse = nil }
            }
        }
    }

    func selectTab(_ tab: Int) {
        guard bible != nil else { return }
        if settingsOpen { closeSettings() }
        let cur = screen.tab
        if tab == cur {
            if tab == 0 {
                if case .feed(.daily, _) = screen { leaveDaily(toBottom: false) }
                else if case .feed = screen { go(.saved, from: .leading) } // the saved feed steps back to its list
                else if screen != .home { go(.home, from: .leading) }
                else { homeScrollToTop += 1 }
            }
            return
        }
        let edge: Edge = tab > cur ? .trailing : .leading
        switch tab {
        case 0: go(.home, from: edge)
        case 1: go(.feed(.read, -1), from: edge)
        case 2: go(.feed(.shuffle, -1), from: edge)
        default:
            if case .feed(let m, _) = screen { browseReturn = .feed(m, -1) } else { browseReturn = .home }
            go(.books, from: edge)
        }
    }

    func back() {
        if settingsOpen { closeSettings(); return }
        switch screen {
        case .feed(let m, _):
            if m == .daily { leaveDaily(toBottom: true) }
            else { go(m == .saved ? .saved : .home, from: .leading) }
        case .saved: go(.home, from: .leading)
        case .books: go(browseReturn, from: .leading)
        case .chapters: go(.books, from: .leading)
        case .verses(let b, _):
            if let bible, bible.chapterCount(b) == 1 { go(.books, from: .leading) } else { go(.chapters(b), from: .leading) }
        case .home: break
        }
    }

    func openDaily() { go(.feed(.daily, dailyIndex), from: .bottom) }

    func leaveDaily(toBottom: Bool) {
        homeScrollToBottom = toBottom
        go(.home, from: .top)
    }

    func openBook(_ b: Int) {
        guard let bible else { return }
        if bible.chapterCount(b) == 1 { go(.verses(b, 1), from: .trailing) } else { go(.chapters(b), from: .trailing) }
    }

    // MARK: data helpers

    var dailyIndex: Int {
        guard let list = bible?.daily, !list.isEmpty else { return 0 }
        let day = Int(floor(Date().timeIntervalSince1970 / 86_400))
        return list[((day % list.count) + list.count) % list.count]
    }

    var readPos: Int? {
        guard let bible, defaults.object(forKey: "read_pos") != nil else { return nil }
        let p = defaults.integer(forKey: "read_pos")
        return p >= 0 && p < bible.count ? p : nil
    }

    // MARK: the Shuffle algorithm

    var shuffleSubtitle: String { algorithmOn ? "An endless feed that learns what you like" : "An endless feed of random verses" }

    /// The likes the algorithm learns from: none while it's off, and only those since it was last cleared.
    func learnedFrom(_ b: Bible) -> [Int] {
        guard algorithmOn else { return [] }
        return likes.newestFirst.filter { (likes.saved[$0] ?? 0) > algorithmCleared }.compactMap { Likes.index(b, $0) }
    }

    /// What the algorithm is doing, under its switch in settings.
    var algorithmState: String {
        guard algorithmOn else { return "Shuffle is completely random" }
        guard let bible else { return "" }
        let a = Algorithm(bible.tags)
        a.setLikes(learnedFrom(bible))
        return a.total >= Algorithm.minPoints ? "Following your likes: \(a.total) of \(Algorithm.maxPoints) points"
            : "Still learning: \(a.total) of \(Algorithm.minPoints) points"
    }

    func setAlgorithm(_ on: Bool) {
        defaults.set(on ? 1 : 0, forKey: "algorithm")
        algorithmOn = on
    }

    /// Forgets the points. The saved verses stay.
    func clearAlgorithm() {
        algorithmCleared = Likes.now
        defaults.set(Int(algorithmCleared), forKey: "algorithm_cleared")
    }

    /// Shuffle as it was left, with the verses ahead chosen from the likes there are now.
    func shuffleFeed(_ bible: Bible) -> ShuffleFeed {
        let s: ShuffleFeed
        if let old = shuffle, old.bible === bible { s = old.feed } else { s = loadShuffle(bible) }
        shuffle = (s, bible)
        s.setLikes(learnedFrom(bible))
        return s
    }

    private func loadShuffle(_ bible: Bible) -> ShuffleFeed {
        var seed = UInt64(bitPattern: Int64(defaults.integer(forKey: "shuffle_seed")))
        if seed == 0 {
            seed = UInt64.random(in: 1...UInt64.max)
            defaults.set(Int(Int64(bitPattern: seed)), forKey: "shuffle_seed")
        }
        var rng = SplitMix64(seed: seed)
        var order = Array(0..<bible.count)
        order.shuffle(using: &rng)
        let algorithm = Algorithm(bible.tags)
        let list = (defaults.string(forKey: "shuffle_feed") ?? "").split(separator: ",").compactMap { Int($0) }
        if list.isEmpty { // from before there was an algorithm: Shuffle was this order, up to shuffle_pos
            let pos = max(0, min(order.count - 1, defaults.integer(forKey: "shuffle_pos")))
            let first = max(0, pos + 1 - ShuffleFeed.remember)
            return ShuffleFeed(algorithm, order: order, first: first, kept: Array(order[first...pos]), used: pos + 1)
        }
        let kept = list.map { bible.indexAtOrAfter($0 >> 16, ($0 >> 8) & 0xFF, $0 & 0xFF) }
        return ShuffleFeed(algorithm, order: order, first: defaults.integer(forKey: "shuffle_first"), kept: kept,
                           used: defaults.integer(forKey: "shuffle_next"))
    }

    /// Remembers the verses seen in Shuffle (by book, chapter and verse, like the likes).
    func saveShuffle(_ bible: Bible, _ place: Int) {
        guard let s = shuffle?.feed, shuffle?.bible === bible else { return }
        let from = max(s.first, min(place, s.seen + 1 - ShuffleFeed.remember))
        let ids = (from...s.seen).map { String(Likes.id(bible, s.at($0))) }
        defaults.set(ids.joined(separator: ","), forKey: "shuffle_feed")
        defaults.set(from, forKey: "shuffle_first")
        defaults.set(s.usedBySeen, forKey: "shuffle_next")
    }

    func share(_ i: Int) {
        guard let bible else { return }
        let body = "\u{201C}\(bible.text[i])\u{201D}\n\u{2014} \(bible.ref(i)) (\(bible.translation.abbr))"
        let vc = UIActivityViewController(activityItems: [body], applicationActivities: nil)
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        var top = scene?.keyWindow?.rootViewController
        while let p = top?.presentedViewController { top = p }
        top?.present(vc, animated: true)
    }

    // MARK: settings

    func openSettings() {
        withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) { settingsOpen = true }
    }

    func closeSettings() {
        withAnimation(.easeIn(duration: 0.18)) { settingsOpen = false }
    }

    /// A live picture of the screen as it is right now, laid over the app (it also blocks taps).
    /// `snapshotView` comes from the render server, so blurs, glass and the animated background are
    /// all in it (drawing the window into an image renders those black).
    private func coverScreen() -> UIView? {
        guard !UIAccessibility.isReduceMotionEnabled,
              let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first?.keyWindow,
              let cover = window.snapshotView(afterScreenUpdates: false) else { return nil }
        cover.frame = window.bounds
        window.addSubview(cover)
        return cover
    }

    private func dissolve(_ cover: UIView, duration: Double, delay: Double = 0) {
        UIView.animate(withDuration: duration, delay: delay, options: [.curveEaseInOut, .allowUserInteraction],
                       animations: { cover.alpha = 0 }) { _ in cover.removeFromSuperview() }
    }

    /// Applies the theme at once under a picture of the old look, which then dissolves away.
    /// The live screen is never blurred: SwiftUI's blur over the whole app rendered the animated
    /// background and the glass bar black for a moment.
    func setTheme(_ t: ThemeStyle) {
        guard t != theme else { return }
        defaults.set(t.rawValue, forKey: "bg_style")
        let cover = coverScreen()
        var tx = Transaction()
        tx.disablesAnimations = true // the tap's spring must not animate the colours underneath
        withTransaction(tx) { theme = t }
        if let cover { dissolve(cover, duration: 0.45, delay: 0.03) }
    }

    /// Loads the new translation in the background; the reading spot is kept by book/chapter/verse.
    /// The screen then swaps to the new text in one step under a picture of the old one, which
    /// dissolves away (a crossfade of two see-through screens would show both at once).
    func setTranslation(_ t: Translation) {
        guard t != translation, let old = bible else { return }
        translation = t
        defaults.set(t.rawValue, forKey: "translation")
        translationGen += 1
        let gen = translationGen
        translationStatus = "Loading \(t.title)\u{2026}"
        let readPos = self.readPos
        let tapped = CACurrentMediaTime()
        DispatchQueue.global(qos: .userInitiated).async {
            let nb = Bible.load(t)
            // Let the option highlight finish gliding first, so it isn't frozen in the picture.
            let wait = max(0, 0.32 - (CACurrentMediaTime() - tapped))
            DispatchQueue.main.asyncAfter(deadline: .now() + wait) {
                guard gen == self.translationGen else { return }
                if let p = readPos {
                    self.defaults.set(nb.indexAtOrAfter(old.book[p], old.chapter[p], old.verse[p]), forKey: "read_pos")
                }
                self.defaults.set(0, forKey: "read_part")
                self.defaults.set(0, forKey: "shuffle_part")
                self.shuffle = nil
                self.savedOrder = self.savedIndexes(nb)
                let cover = self.coverScreen()
                var tx = Transaction()
                tx.disablesAnimations = true
                withTransaction(tx) {
                    self.bible = nb
                    self.screenID = UUID()
                    self.translationStatus = "\(nb.translation.title)  \u{2713}"
                }
                if let cover { self.dissolve(cover, duration: 0.3, delay: 0.03) }
            }
        }
    }
}

/// Small, fast, seedable random generator (so Shuffle keeps the same order between launches).
struct SplitMix64: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
