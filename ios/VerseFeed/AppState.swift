import SwiftUI
import UIKit
import Accelerate

enum FeedMode: Int {
    case read = 0
    case shuffle = 1
    case daily = 2 // today's verse in context: part of Home, keeps its own place
    case saved = 3 // swiping through the liked verses: part of Home
    case linked = 4 // a verse a note links to, in context: keeps its own place, Back returns to the note's feed
    case topic = 5 // a topic's verses: part of Home
    case noted = 6 // the verses you've written notes on: part of Home

    var posKey: String { ["read_pos", "shuffle_pos", "daily_pos", "saved_pos", "linked_pos", "topic_pos", "noted_pos"][rawValue] }
    var partKey: String { ["read_part", "shuffle_part", "daily_part", "saved_part", "linked_part", "topic_part", "noted_part"][rawValue] }

    /// The feeds over a list of verses, each opened from a page off Home.
    var isList: Bool { self == .saved || self == .topic || self == .noted }

    /// The page a feed over a list is opened from.
    var listPage: Screen { self == .topic ? .topics : self == .noted ? .notes : .saved }

    /// The feed a note's link was followed from (what `.linked` belongs to).
    static var linkedFrom: FeedMode = .read
}

enum Screen: Equatable {
    case home
    case feed(FeedMode, Int) // start index (-1 = where you left off)
    case books
    case chapters(Int)
    case verses(Int, Int)
    case saved // the list of liked verses (part of Home)
    case streak // the calendar of days opened (part of Home)
    case stats // your recap, favourite topics and Bible progress (part of Home)
    case testament(Int) // a testament's books, from Statistics
    case notes // your notes (part of Home)
    case topics // your top ten topics (part of Home)
    case settings(String) // Settings ("") and its pages (part of Home)

    /// The pages off Home: Back (or a swipe to the right) returns to it.
    var isHomePage: Bool {
        switch self {
        case .saved, .streak, .stats, .testament, .notes, .topics, .settings: return true
        default: return false
        }
    }

    var isFeed: Bool {
        if case .feed = self { return true }
        return false
    }

    /// Which bottom-bar tab this screen belongs to.
    var tab: Int {
        switch self {
        case .home, .saved, .streak, .stats, .testament, .notes, .topics, .settings: return 0
        case .feed(let m0, _):
            let m = m0 == .linked ? FeedMode.linkedFrom : m0
            return m == .read ? 1 : m == .shuffle ? 2 : 0
        case .books, .chapters, .verses: return 3
        }
    }
}

/// App-wide state: navigation, the loaded Bible, settings, and saved positions.
final class AppState: ObservableObject {
    @Published var bible: Bible?
    @Published var screen: Screen = .home {
        didSet { if oldValue.tab == 3 && screen.tab != 3 { searchFilter.clear() } } // left the Search tab
    }
    @Published var screenID = UUID()
    @Published var pushEdge: Edge = .trailing
    @Published var theme: ThemeStyle
    @Published var translation: Translation
    @Published var settingsOpen = false
    /// The settings card is on screen: true from opening until its closing animation has finished.
    @Published var settingsShown = false
    // The one search: its words and filter (shared by the Search tab and the search over Home).
    let searchFilter = SearchFilter()
    @Published var searchQuery = ""
    @Published var savedQuery = "" // Saved verses' own search
    @Published var compare: CompareInfo? // the verse whose translations are being compared
    @Published var compareLeaving = false
    @Published var filterOpen = false
    /// The search over Home: how far it has come down (0 to 1, more while still pulling), and whether it's open.
    @Published var spot: CGFloat = 0
    @Published var spotOpen = false
    var settingsTop: Int? // the section Settings is scrolled to (kept when it is rebuilt)
    @Published var styleVersion = 0 // bumped when every screen has to be made again (text, custom colour)
    @Published var translationStatus = ""
    @Published var homeScrollToBottom = false
    @Published var homeScrollToTop = 0 // bumped when Home is tapped while already on Home
    @Published var counterVerse: Int? // the feed's "verse x/N"; lives outside the sliding screens
    @Published var toast: String? // a short message above the bottom bar
    var browseReturn: Screen = .home // where Books' back arrow goes

    // A sideways swipe under way (see Swipe.swift)
    let strip = Strip()
    @Published var beside: ScreenLayer? // the screen being swiped in, or out
    @Published var side: CGFloat = 1 // which side it's on: 1 = right
    @Published var besideCounter: Int?
    @Published var counterStays = false // the last change of screen was from one feed to another
    weak var besideFeed: FeedController? // the feed being swiped in
    var swipe: SwipeInfo?
    var swipeLink: CADisplayLink?
    var swipeFrom: CGFloat = 0
    var swipeStart: CFTimeInterval = 0
    var swipeSeconds: Double = 0

    let likes = Likes(defaults: .standard)
    let myNotes = MyNotes(defaults: .standard)
    /// The note being written, while its card is open, and what it says so far.
    @Published var noteEditing: NoteEditing?
    /// The note card is shrinking back into its pencil (it leaves the screen once that's done).
    @Published var noteLeaving = false
    var noteDraft = ""
    let tracker = Tracker(defaults: .standard)
    var savedOrder: [Int] = [] // the liked verses as indexes into this translation, newest first
    var topicOrder: [Int] = [] // the verses of the topic last opened
    var notedOrder: [Int] = [] // the verses of the notes listed (as searched)
    var notesQuery = "" // the search on Your notes
    var notesTop: Int? // where the notes list was scrolled to
    let topicViews = TopicViews(defaults: .standard)
    /// The guided tour of Home: on screen, on its way out, where its targets are, and where Home should scroll.
    @Published var tourOn = false
    @Published var tourLeaving = false
    let tourFrames = TourFrames()
    @Published var tourScroll: String?
    let reminder = Reminder()
    var savedTop: Int? // where the saved list was scrolled to
    private var toastGen = 0
    private var themeCovers: [UIView] = []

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

    /// The timing test: frames are measured (see HitchMeter).
    lazy var hitchLog: Bool = {
        let on = uiTest && UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)["hitchlog"] != nil
        if on { HitchMeter.shared.start() }
        return on
    }()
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
    private var algorithmCleared = Int64(UserDefaults.standard.integer(forKey: "algorithm_cleared"))
    private var translationGen = 0

    init() {
        Fonts.load()
        theme = ThemeStyle(rawValue: UserDefaults.standard.integer(forKey: "bg_style")) ?? .colorful
        translation = Translation(rawValue: UserDefaults.standard.integer(forKey: "translation")) ?? .web
        let t = translation
        tracker.markToday()
        DispatchQueue.global(qos: .userInitiated).async {
            let b = Bible.load(t)
            // Read the verse notes once the app is up, so the first info tap opens them at once.
            DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 1) { _ = Notes.load(codes: b.codes) }
            DispatchQueue.main.async {
                _ = self.hitchLog // timing test runs: the frame meter starts now
                self.bible = b
                self.topicOrder = self.topicTag.map { self.topicVerses(b, $0) } ?? []
                self.reminder.app = self
                self.reminder.schedule(b)
                self.translationStatus = b.translation.title
                self.backdrop.animate(to: Palettes.forVerse(self.dailyIndex))
                self.applyLaunchScreen()
                if self.reminder.takePending() { self.openDaily() } // opened by a tap on the daily notification
                else { DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { self.maybeTour() } } // the first time only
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
        case "settings": screen = .settings("")
        case "saved":
            if let b = bible, likes.count == 0 { for i in [0, 1, 8, 26136, 14236] { likes.add(Likes.id(b, i), time: Int64(1_700_000_000_000 + i)) } }
            screen = .saved
        case "saved-empty": screen = .saved
        case "streak": screen = .streak
        case "progress", "stats": screen = .stats
        case "notes": screen = .notes
        case "topics": screen = .topics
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
        if hitchLog { HitchMeter.shared.mark("go to \(s)") }
        finishSwipe()
        pushEdge = edge
        counterStays = screen.isFeed && s.isFeed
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
        finishSwipe()
        if settingsOpen { closeSettings() }
        let cur = screen.tab
        if tab == cur {
            if case .feed(.linked, _) = screen { leaveLinked() } // back to the feed its note was in
            else if tab == 0 {
                if case .feed(.daily, _) = screen { leaveDaily(toBottom: false) }
                else if case .feed(let m, _) = screen { go(m.listPage, from: .leading) } // a list's feed steps back to its page
                else if screen != .home { go(.home, from: .leading) }
                else { homeScrollToTop += 1 }
            }
            return
        }
        let edge: Edge = tab > cur ? .trailing : .leading
        if tab == 3 { browseReturn = booksReturn }
        go(tabScreen(tab), from: edge)
    }

    func tabScreen(_ tab: Int) -> Screen {
        [.home, .feed(.read, -1), .feed(.shuffle, -1), .books][tab]
    }

    /// Where Books' back arrow goes if it's opened from here.
    var booksReturn: Screen {
        if case .feed(let m, _) = screen { return .feed(m, -1) }
        return .home
    }

    /// The verse a feed shows, for the counter at the top.
    func feedShows(_ verse: Int, layer: UUID) {
        if layer == screenID { counterVerse = verse } else if layer == beside?.id { besideCounter = verse }
    }

    func back() {
        finishSwipe()
        if settingsOpen { closeSettings(); return }
        if filterOpen { filterOpen = false; return }
        if spotOpen { closeSpot(); return }
        if compare != nil { closeCompare(); return }
        if noteEditing != nil { closeNote(noteDraft); return }
        if tourOn { closeTour(); return }
        switch screen {
        case .feed(let m, _):
            if m == .linked { leaveLinked() }
            else if m == .daily { leaveDaily(toBottom: true) }
            else { go(m.isList ? m.listPage : .home, from: .leading) }
        case .testament: go(.stats, from: .leading)
        case .saved, .streak, .stats, .notes, .topics: go(.home, from: .leading)
        case .settings(let p): go(p.isEmpty ? .home : .settings(""), from: .leading)
        case .books: go(browseReturn, from: .leading)
        case .chapters: go(.books, from: .leading)
        case .verses(let b, _):
            if let bible, bible.chapterCount(b) == 1 { go(.books, from: .leading) } else { go(.chapters(b), from: .leading) }
        case .home: break
        }
    }

    func openDaily() { go(.feed(.daily, dailyIndex), from: .bottom) }

    /// Opens the card for your note on a verse, grown out of its pencil.
    func openNote(_ id: Int, ref: String, from: CGRect) {
        guard noteEditing == nil, !settingsOpen else { return }
        noteDraft = myNotes.text(id)
        noteLeaving = false
        noteEditing = NoteEditing(id: id, ref: ref, from: from) // the card animates itself in
        if hitchLog { HitchMeter.shared.mark("note card open") }
    }

    /// Saves the note (an empty one is deleted) and shrinks its card back into the pencil.
    func closeNote(_ text: String) {
        guard let e = noteEditing, !noteLeaving else { return }
        let changed = myNotes.set(e.id, text), has = myNotes.has(e.id)
        if hitchLog { HitchMeter.shared.mark("note card close") }
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        // The card stays on screen while it shrinks back into its pencil (a view's own removal
        // transition is all SwiftUI animates, so the card animates itself out first).
        noteLeaving = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) { [weak self] in
            guard let self, self.noteLeaving else { return }
            self.noteEditing = nil
            self.noteLeaving = false
        }
        NotificationCenter.default.post(name: MyNotes.closed, object: e.id)
        if changed { say(has ? "Note saved" : "Note deleted") }
    }

    /// A verse a note links to, in context. Like today's verse it keeps its own place: the place in Read
    /// stays where it was, and Back returns to the feed the link was in.
    func openLinked(_ verse: Int) {
        if case .feed(let m, _) = screen {
            if m != .linked { FeedMode.linkedFrom = m }
        } else {
            FeedMode.linkedFrom = .read
        }
        go(.feed(.linked, verse), from: .trailing)
    }

    /// Back from a linked verse to the feed its note was in, at the verse it was on.
    func leaveLinked() {
        let m = FeedMode.linkedFrom
        go(m.isList && order(m).isEmpty ? m.listPage : .feed(m, -1), from: .leading)
    }

    /// The verses a feed over a list runs through.
    func order(_ m: FeedMode) -> [Int] { m == .topic ? topicOrder : m == .noted ? notedOrder : savedOrder }

    /// A topic's verses as a feed, in a random order (like Shuffle, without the learning). The last topic
    /// you opened keeps its order and your place; another topic gets an order of its own.
    func openTopic(_ t: Int) {
        guard let bible else { return }
        let same = t == topicTag && defaults.integer(forKey: "topic_seed") != 0
        if !same {
            defaults.set(t, forKey: "topic_tag")
            defaults.set(0, forKey: "topic_pos")
            defaults.set(0, forKey: "topic_part")
            defaults.set(Int(AppState.newSeed()), forKey: "topic_seed")
        }
        topicOrder = topicVerses(bible, t)
        go(.feed(.topic, same ? -1 : 0), from: .trailing)
    }

    /// A seed for a topic's order: any 32-bit number but 0 (which means none yet).
    static func newSeed() -> Int32 {
        let s = Int32.random(in: .min ... .max)
        return s == 0 ? 1 : s
    }

    /// Topic t's verses, shuffled by its seed (the same order every time for the same seed, on every platform).
    func topicVerses(_ b: Bible, _ t: Int) -> [Int] {
        var seed = Int32(truncatingIfNeeded: defaults.integer(forKey: "topic_seed"))
        if seed == 0 { // a topic opened before topics were shuffled
            seed = AppState.newSeed()
            defaults.set(Int(seed), forKey: "topic_seed")
        }
        return AppState.seededShuffle(b.tags.lists[t].map(Int.init), seed: seed)
    }

    /// A copy of list in an order set by seed (Fisher-Yates, with the small generator mulberry32, as on
    /// Android and the web).
    static func seededShuffle(_ list: [Int], seed: Int32) -> [Int] {
        var out = list
        var a = UInt32(bitPattern: seed)
        var i = out.count - 1
        while i > 0 {
            a = a &+ 0x6D2B79F5
            var t = (a ^ (a >> 15)) &* (1 | a)
            t = (t &+ ((t ^ (t >> 7)) &* (61 | t))) ^ t
            let r = UInt64(t ^ (t >> 14)) // 0 to 2^32 - 1
            let j = Int((r * UInt64(i + 1)) >> 32)
            out.swapAt(i, j)
            i -= 1
        }
        return out
    }

    var topicTag: Int? {
        guard defaults.object(forKey: "topic_tag") != nil else { return nil }
        let t = defaults.integer(forKey: "topic_tag")
        return t >= 0 ? t : nil
    }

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

    /// What Shuffle does, under the algorithm's switch in settings.
    var algorithmState: String { algorithmOn ? "Shuffle follows your likes" : "Shuffle is completely random" }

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

    /// The search over Home, let go far enough down: it comes the rest of the way, with the keyboard.
    func openSpot() {
        if hitchLog { HitchMeter.shared.mark("spot open") }
        withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : .spring(response: 0.32, dampingFraction: 0.8)) {
            spot = 1
            spotOpen = true
        }
    }

    /// Back up and away; at once when a result was opened.
    func closeSpot(animated: Bool = true) {
        guard spot > 0 || spotOpen else { return }
        searchFilter.clear() // the next search starts unfiltered
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        withAnimation(animated && !UIAccessibility.isReduceMotionEnabled ? .easeIn(duration: 0.24) : nil) {
            spot = 0
            spotOpen = false
        }
    }

    /// versefeed://verse/JHN%203:16, from a widget: that verse in context (once the Bible has loaded).
    func openURL(_ url: URL) {
        guard url.scheme == "versefeed", url.host == "verse" else { return }
        let ref = url.path.removingPercentEncoding?.trimmingCharacters(in: CharacterSet(charactersIn: "/")) ?? ""
        guard let b = bible else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in self?.openURL(url) }
            return
        }
        let parts = ref.split(separator: " ")
        guard parts.count == 2, let book = b.codes[String(parts[0])] else { return }
        let cv = parts[1].split(separator: ":")
        guard cv.count == 2, let c = Int(cv[0]), let v = Int(cv[1]) else { return }
        let i = b.indexOf(book, c, v) ?? b.indexAtOrAfter(book, c, v)
        closeSpot(animated: false)
        filterOpen = false
        if noteEditing != nil { closeNote(noteDraft) }
        if compare != nil { closeCompare() }
        openLinked(i)
    }

    /// Settings is a screen of its own now (it was a card over Home).
    func openSettings() {
        if hitchLog { HitchMeter.shared.mark("settings open") }
        settingsTop = nil // from the top
        go(.settings(""), from: .trailing)
    }

    func closeSettings() {
        settingsOpen = false
        settingsShown = false
    }

    /// Text size, lines or font changed: every screen is made again with them, under a picture of the old
    /// look that fades away.
    func textChanged() {
        Fonts.load()
        restyle()
    }

    /// Everything drawn again in the colours and fonts there are now (the custom colour went light or dark,
    /// the text changed). A picture of the old look covers the change and fades away.
    func restyle() {
        finishSwipe()
        let cover = coverScreen()
        var tx = Transaction()
        tx.disablesAnimations = true
        withTransaction(tx) {
            styleVersion += 1
            screenID = UUID()
            objectWillChange.send()
        }
        if let cover { dissolve(cover, duration: 0.35, delay: 0.05) }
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

    /// Applies the theme at once under pictures of the old look, which go out of focus into the new one:
    /// sharp old, blurred old, blurred new, and then the live screen, each melting into the next without
    /// a stop. The pictures are only faded, so it never misses a frame, and the blur has no tint.
    func setTheme(_ t: ThemeStyle) {
        guard t != theme else { return }
        finishSwipe()
        defaults.set(t.rawValue, forKey: "bg_style")
        themeCovers.forEach { $0.removeFromSuperview() }
        themeCovers = []
        var tx = Transaction()
        tx.disablesAnimations = true // the tap's spring must not animate the colours underneath
        guard !UIAccessibility.isReduceMotionEnabled,
              let window = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first?.keyWindow,
              let root = window.rootViewController?.view else {
            withTransaction(tx) { theme = t }
            return
        }
        // The bottom bar is glass and can't be drawn into a picture; its own part just crossfades.
        let full = window.bounds, barTop = full.height - window.safeAreaInsets.bottom - BottomBar.height
        let above = CGRect(x: 0, y: 0, width: full.width, height: barTop)
        let bar = CGRect(x: 0, y: barTop, width: full.width, height: full.height - barTop)
        guard let sharp = window.resizableSnapshotView(from: above, afterScreenUpdates: false, withCapInsets: .zero),
              let oldBar = window.resizableSnapshotView(from: bar, afterScreenUpdates: false, withCapInsets: .zero) else {
            withTransaction(tx) { theme = t }
            return
        }
        let oldSoft = AppState.softPicture(root, above, fresh: false)
        func put(_ v: UIView, _ r: CGRect) {
            v.frame = r
            v.isUserInteractionEnabled = false
            window.addSubview(v)
            themeCovers.append(v)
        }
        put(oldSoft, above)
        put(sharp, above)
        put(oldBar, bar)
        let mine = themeCovers
        withTransaction(tx) { theme = t }
        DispatchQueue.main.async { // the new look is there by now, under the pictures
            guard self.themeCovers == mine else { return }
            let newSoft = AppState.softPicture(root, above, fresh: true)
            newSoft.frame = above
            newSoft.isUserInteractionEnabled = false
            window.insertSubview(newSoft, belowSubview: oldSoft)
            self.themeCovers.append(newSoft)
            func fade(_ v: UIView, _ from: Double, _ to: Double) {
                UIView.animate(withDuration: to - from, delay: from, options: [.curveEaseInOut, .allowUserInteraction], animations: { v.alpha = 0 })
            }
            fade(sharp, 0, 0.19)
            fade(oldSoft, 0.1, 0.34)
            fade(newSoft, 0.25, 0.5)
            fade(oldBar, 0.06, 0.4)
            let all = self.themeCovers
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                all.forEach { $0.removeFromSuperview() }
                if self.themeCovers == all { self.themeCovers = [] }
            }
        }
    }

    /// A small, heavily blurred picture of part of a view, to be shown enlarged.
    private static func softPicture(_ v: UIView, _ part: CGRect, fresh: Bool) -> UIImageView {
        let scale: CGFloat = 0.25
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        format.preferredRange = .standard
        let size = CGSize(width: ceil(part.width * scale), height: ceil(part.height * scale))
        let whole = CGRect(x: -part.minX * scale, y: -part.minY * scale, width: v.bounds.width * scale, height: v.bounds.height * scale)
        let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            v.drawHierarchy(in: whole, afterScreenUpdates: fresh)
        }
        let out = UIImageView(image: image.cgImage.flatMap(soften).map { UIImage(cgImage: $0) } ?? image)
        out.contentMode = .scaleToFill
        return out
    }

    private static func soften(_ image: CGImage) -> CGImage? {
        guard let format = vImage_CGImageFormat(bitsPerComponent: 8, bitsPerPixel: 32, colorSpace: CGColorSpaceCreateDeviceRGB(),
                                                bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue)),
              var a = try? vImage_Buffer(cgImage: image, format: format) else { return nil }
        defer { a.free() }
        guard var b = try? vImage_Buffer(width: Int(a.width), height: Int(a.height), bitsPerPixel: 32) else { return nil }
        defer { b.free() }
        for _ in 0..<2 { // there and back, so the result ends up where it began
            vImageTentConvolve_ARGB8888(&a, &b, nil, 0, 0, 9, 9, nil, vImage_Flags(kvImageEdgeExtend))
            vImageTentConvolve_ARGB8888(&b, &a, nil, 0, 0, 9, 9, nil, vImage_Flags(kvImageEdgeExtend))
        }
        return try? a.createCGImage(format: format)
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
                self.finishSwipe()
                if let p = readPos {
                    self.defaults.set(nb.indexAtOrAfter(old.book[p], old.chapter[p], old.verse[p]), forKey: "read_pos")
                }
                self.defaults.set(0, forKey: "read_part")
                self.defaults.set(0, forKey: "shuffle_part")
                self.shuffle = nil
                self.savedOrder = self.savedIndexes(nb)
                self.topicOrder = self.topicTag.map { self.topicVerses(nb, $0) } ?? []
                self.notedOrder = self.matchingNotes.compactMap { Likes.index(nb, $0.id) }
                self.reminder.schedule(nb)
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
