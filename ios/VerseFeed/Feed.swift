import SwiftUI
import UIKit

// MARK: - Feed data

/// What a feed shows: the order of verses (Read and today's verse go in Bible order, Saved through
/// your likes, Shuffle endlessly) split into pages of at most six lines. A page key packs
/// (position in the feed, part of the verse).
final class FeedSource {
    let bible: Bible
    let mode: FeedMode
    let order: [Int]?
    let shuffle: ShuffleFeed?
    let paginator: Paginator

    init(bible: Bible, mode: FeedMode, order: [Int]?, shuffle: ShuffleFeed?, textWidth: CGFloat) {
        self.bible = bible
        self.mode = mode
        self.order = order
        self.shuffle = shuffle
        paginator = Paginator(textWidth: textWidth)
    }

    static func key(_ seq: Int, _ part: Int) -> Int { seq << 8 | part }
    static func seq(_ key: Int) -> Int { key >> 8 }
    static func part(_ key: Int) -> Int { key & 0xFF }

    /// The places this feed runs between (Shuffle never ends).
    var firstPlace: Int { shuffle?.first ?? 0 }
    var lastPlace: Int { shuffle != nil ? Int.max >> 9 : (order?.count ?? bible.count) - 1 }
    func verse(atSeq s: Int) -> Int { shuffle?.at(s) ?? order?[s] ?? s }
    func verse(_ key: Int) -> Int { verse(atSeq: FeedSource.seq(key)) }

    func parts(_ key: Int) -> Int {
        let v = verse(key)
        return paginator.parts(v, bible.text[v])
    }

    func next(_ key: Int) -> Int? {
        let s = FeedSource.seq(key), p = FeedSource.part(key)
        if p + 1 < parts(key) { return key + 1 }
        return s < lastPlace ? FeedSource.key(s + 1, 0) : nil
    }

    func prev(_ key: Int) -> Int? {
        let s = FeedSource.seq(key), p = FeedSource.part(key)
        if p > 0 { return key - 1 }
        guard s > firstPlace else { return nil }
        let pk = FeedSource.key(s - 1, 0)
        return FeedSource.key(s - 1, parts(pk) - 1)
    }
}

/// One feed screen's state; created once per visit (kept by @StateObject).
final class FeedSession: ObservableObject {
    let source: FeedSource
    let startKey: Int
    @Published var counterVerse: Int

    init(app: AppState, bible: Bible, mode: FeedMode, start: Int, textWidth: CGFloat) {
        let list = app.order(mode)
        let order: [Int]? = mode.isList ? (list.isEmpty ? [0] : list) : nil // fixed while you swipe through it
        let shuffle = mode == .shuffle ? app.shuffleFeed(bible) : nil
        let src = FeedSource(bible: bible, mode: mode, order: order, shuffle: shuffle, textWidth: textWidth)
        let d = app.defaults
        var seq = start >= 0 ? start : d.integer(forKey: mode.posKey)
        seq = max(src.firstPlace, min(shuffle?.seen ?? src.lastPlace, seq))
        var part = start >= 0 ? 0 : d.integer(forKey: mode.partKey)
        part = max(0, min(src.parts(FeedSource.key(seq, 0)) - 1, part))
        d.set(seq, forKey: mode.posKey)
        d.set(part, forKey: mode.partKey)
        if mode == .shuffle { app.saveShuffle(bible, seq) }
        source = src
        startKey = FeedSource.key(seq, part)
        counterVerse = src.verse(atSeq: seq)
    }
}

// MARK: - Page

/// One page's content plus how far it has arrived on screen (0 = off screen, 1 = settled).
final class PageModel: ObservableObject {
    let key: Int
    let verseIndex: Int
    let ref: String
    let chunk: String
    let words: [String]
    let part: Int
    let parts: Int
    @Published var progress: Double
    @Published var liked = false
    @Published var pops: [Int] = [] // double-tap hearts in flight
    /// The notes on the verse, while they're open.
    @Published var notes: Notes.Result?
    /// False while they fold away (and once they're gone).
    @Published var notesOpen = false
    /// Your own note on the verse: whether there is one, and whether its card is open.
    @Published var hasNote = false
    @Published var writing = false
    var writeFrame: CGRect = .zero // where the pencil is (the card grows out of it)
    /// Where the open notes are on screen, and whether they scroll (then a swipe on them is theirs).
    var notesFrame: CGRect = .zero
    var notesScroll = false
    /// Where the heart, Share and info buttons are: a double tap there isn't a like.
    var actsFrame: CGRect = .zero
    /// Where the verse box and its compare button are (a hold on the box opens the notes; the compare card grows out of the button).
    var boxFrame: CGRect = .zero
    var compareFrame: CGRect = .zero
    let abbr: String

    init(key: Int, source: FeedSource, progress: Double) {
        self.key = key
        let v = source.verse(key)
        verseIndex = v
        ref = source.bible.ref(v)
        part = FeedSource.part(key)
        parts = source.parts(key)
        chunk = source.paginator.chunk(source.bible.text[v], part: part)
        words = chunk.components(separatedBy: " ")
        abbr = source.bible.translation.abbr
        self.progress = progress
    }
}

/// The screen's safe-area insets, shared by all pages. Pages ignore their own safe area (it would
/// change as they slide off screen and make them jitter) and pad by these instead.
final class PageMetrics: ObservableObject {
    @Published var top: CGFloat = 0
    @Published var bottom: CGFloat = 0
}

struct PageView: View {
    @ObservedObject var model: PageModel
    @ObservedObject var metrics: PageMetrics
    let colors: FeedColors
    let showContext: Bool
    let showWrite: Bool
    let bottomInset: CGFloat
    let onShare: () -> Void
    let onContext: () -> Void
    let onLike: () -> Void
    let onDoubleTap: () -> Void
    let onInfo: () -> Void
    let onWrite: () -> Void
    let onCompare: () -> Void
    let onLink: (URL) -> Void
    let light: Bool

    @State private var baseHeight: CGFloat = 0 // the box without its notes
    @State private var pageHeight: CGFloat = 0

    // Arrival choreography over the whole swipe: the box fades in first, the words follow as it
    // lands, the buttons come last. A leaving page plays it in reverse.
    private static let boxEnd = 0.55, wordsStart = 0.40, wordsEnd = 0.92, buttonsStart = 0.60, buttonsEnd = 0.95

    var body: some View {
        let r = model.progress
        let box = easeOut(clamp01(r / PageView.boxEnd))
        let words = (r - PageView.wordsStart) / (PageView.wordsEnd - PageView.wordsStart)
        let btn = easeOut(clamp01((r - PageView.buttonsStart) / (PageView.buttonsEnd - PageView.buttonsStart)))
        VStack(spacing: 18) {
            Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(model.ref.uppercased())
                        .font(.app(size: 12, weight: .bold))
                        .tracking(1.4)
                        .foregroundStyle(colors.sub)
                    Text(revealed(words))
                        .font(.app(size: Paginator.fontSize, design: .serif))
                        .lineSpacing(6)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                    if model.parts > 1 {
                        HStack(spacing: 5) {
                            ForEach(0..<model.parts, id: \.self) { i in
                                Circle()
                                    .fill(i == model.part ? colors.sub : Color.clear)
                                    .overlay(Circle().stroke(colors.sub, lineWidth: 1))
                                    .frame(width: 6, height: 6)
                            }
                        }
                        .padding(.top, 4)
                    }
                }
                // Outside the stack above, so it adds no spacing: while it has no height the box doesn't
                // move at all (a -12 padding can't take away space from a view that has none, so the
                // box used to jump 12 pt when the notes came and went).
                if let notes = model.notes {
                    NotesPanel(result: notes, abbr: model.abbr, ref: model.ref, colors: colors, maxHeight: notesMax,
                               open: model.notesOpen, onFrame: { [weak m = model] f, s in m?.notesFrame = f; m?.notesScroll = s },
                               onLink: onLink)
                }
            }
            .padding(22)
            .background(GeometryReader { g in
                Color.clear.onAppear { if model.notes == nil { baseHeight = g.size.height } }
                    .onChange(of: g.size.height) { _, h in if model.notes == nil { baseHeight = h } }
            })
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(colors.boxFill))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(colors.boxStroke, lineWidth: 1))
            .background(GeometryReader { g in
                Color.clear
                    .onAppear { model.boxFrame = g.frame(in: .global) }
                    .onChange(of: g.frame(in: .global)) { _, f in model.boxFrame = f }
            })
            .overlay(alignment: .topTrailing) {
                ForEach(model.pops, id: \.self) { n in
                    PopHeart(light: light, lean: 7 + Double(n * 5 % 9)) { model.pops.removeAll { $0 == n } }
                        .offset(x: 16, y: -32) // centred on the corner
                }
            }
            .padding(.horizontal, 18)
            .opacity(box)
            .scaleEffect(0.92 + 0.08 * box)
            .offset(y: (1 - box) * 24)

            // Wraps (centred): with big text or a wide font, a button moves down whole rather than
            // breaking its word.
            FlowLayout(spacing: 8, centered: true, hug: true) {
                if showContext { pill("Read in context", action: onContext) }
                // The round buttons stay together: when the row is too narrow, "Read in context" takes a
                // line of its own.
                HStack(spacing: 8) {
                    Button(action: onLike) {
                        HeartIcon(on: model.liked, size: 21, color: colors.text)
                            .frame(width: 52, height: 35)
                            .background(Capsule().fill(colors.pill))
                    }
                    .buttonStyle(BounceStyle())
                    .accessibilityLabel(model.liked ? "Unlike" : "Like")
                    if showWrite {
                        NoteButton(colors: colors, light: light, on: model.writing, has: model.hasNote, action: onWrite)
                            .background(GeometryReader { g in
                                Color.clear
                                    .onAppear { model.writeFrame = g.frame(in: .global) }
                                    .onChange(of: g.frame(in: .global)) { _, f in model.writeFrame = f }
                            })
                    }
                    VerseInfoButton(colors: colors, light: light, open: model.notesOpen, action: onInfo)
                    // Share, then both translations of this verse on a card, at the far right.
                    iconButton("square.and.arrow.up", label: "Share", action: onShare)
                    iconButton("rectangle.split.2x1", label: "Compare translations", action: onCompare)
                        .accessibilityIdentifier("CompareButton")
                        .background(GeometryReader { g in
                            Color.clear
                                .onAppear { model.compareFrame = g.frame(in: .global) }
                                .onChange(of: g.frame(in: .global)) { _, f in model.compareFrame = f }
                        })
                }
            }
            .background(GeometryReader { g in
                Color.clear
                    .onAppear { model.actsFrame = g.frame(in: .global) }
                    .onChange(of: g.frame(in: .global)) { _, f in model.actsFrame = f }
            })
            .opacity(btn)
            .offset(y: (1 - btn) * 10)
            Spacer(minLength: 0)
        }
        .padding(.top, metrics.top + 64)
        .padding(.bottom, metrics.bottom + bottomInset)
        // Depth: pages shrink as they move away from the centre and fade out completely at the
        // screen's edge, so verses and their boxes fade in and out as you scroll.
        .scaleEffect(0.92 + 0.08 * r)
        .opacity(r)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(GeometryReader { g in
            Color.clear.onAppear { pageHeight = g.size.height }.onChange(of: g.size.height) { _, h in pageHeight = h }
        })
        // A double tap likes the verse: the feed sees it (a SwiftUI double-tap gesture here would hold
        // every button's tap back until it was sure there wasn't a second one).
    }

    /// Six lines of notes and the heading above them, or what's left of the screen if that's less.
    private var notesMax: CGFloat {
        let most = NotesPanel.lines * NotesPanel.line + 22
        guard pageHeight > 0, baseHeight > 0 else { return most }
        let room = pageHeight - (metrics.top + 64) - (metrics.bottom + bottomInset) - baseHeight - 18 - max(35, model.actsFrame.height) - 31
        return max(3 * NotesPanel.line, min(most, room))
    }

    /// The verse with its words fading in one after another, in reading order.
    private func revealed(_ progress: Double) -> AttributedString {
        let n = model.words.count
        var out = AttributedString()
        for (i, w) in model.words.enumerated() {
            var piece = AttributedString(i < n - 1 ? w + " " : w)
            let start = n > 1 ? 0.45 * Double(i) / Double(n - 1) : 0
            piece.foregroundColor = colors.text.opacity(clamp01((progress - start) / 0.55))
            out += piece
        }
        return out
    }

    /// A round button with an icon, as the others under the verse.
    private func iconButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.app(size: 16, weight: .semibold))
                .foregroundStyle(colors.text)
                .frame(width: 35, height: 35)
                .background(Circle().fill(colors.pill))
        }
        .buttonStyle(BounceStyle())
        .accessibilityLabel(label)
    }

    private func pill(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.app(size: 14, weight: .bold))
                .foregroundStyle(colors.text)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(Capsule().fill(colors.pill))
        }
        .buttonStyle(BounceStyle())
    }
}

final class PageController: UIHostingController<PageView> {
    let model: PageModel

    init(model: PageModel, metrics: PageMetrics, colors: FeedColors, showContext: Bool, showWrite: Bool, bottomInset: CGFloat,
         light: Bool, onShare: @escaping () -> Void, onContext: @escaping () -> Void,
         onLike: @escaping () -> Void, onDoubleTap: @escaping () -> Void, onInfo: @escaping () -> Void,
         onWrite: @escaping () -> Void, onCompare: @escaping () -> Void, onLink: @escaping (URL) -> Void) {
        self.model = model
        super.init(rootView: PageView(model: model, metrics: metrics, colors: colors, showContext: showContext,
                                      showWrite: showWrite, bottomInset: bottomInset, onShare: onShare, onContext: onContext,
                                      onLike: onLike, onDoubleTap: onDoubleTap, onInfo: onInfo, onWrite: onWrite,
                                      onCompare: onCompare, onLink: onLink, light: light))
        safeAreaRegions = []
        view.backgroundColor = .clear
    }

    @MainActor required dynamic init?(coder: NSCoder) { fatalError("not used") }
}

// MARK: - Pager

/// Full-screen vertical pager, a direct port of the Android app's VersePager so it feels the same:
/// the page follows your finger; a quick flick or a drag past 12% of the screen turns the page;
/// pages settle in 90-200 ms starting at your finger's speed; touching a settling page finishes it
/// so swipes chain; the ends rubber-band. Only three pages exist (previous, current, next).
final class FeedController: UIViewController, UIGestureRecognizerDelegate {
    private static let distanceThreshold: CGFloat = 0.12
    private static let flingThreshold: CGFloat = 180 // points per second
    /// Scales every page-settle duration (0.88 = 12% snappier than the Android timings).
    private static let snap: Double = 0.88
    private static let minSettle: Double = 0.09 * snap
    private static let maxSettle: Double = 0.20 * snap
    private static let decelerate: Double = 1.5

    private let source: FeedSource
    private let colors: FeedColors
    private let bottomInset: CGFloat
    private let backdrop: Backdrop
    private let onPageChanged: (Int) -> Void
    private let onShare: (Int) -> Void
    private let onContext: (Int) -> Void
    private let onOpenVerse: (Int) -> Void
    private let onWrite: (Int, String, CGRect) -> Void // verse id, reference, where its pencil is
    var onCompare: ((Int, CGRect) -> Void)? // verse, where its compare button is
    private let myNotes: MyNotes
    private var noteObserver: NSObjectProtocol?
    private let likes: Likes
    private let onLikes: () -> Void
    private let light: Bool
    private let likeHaptic = UIImpactFeedbackGenerator(style: .medium)
    private var popCount = 0

    private var keys: [Int?] = [nil, nil, nil]
    private var pages: [PageController?] = [nil, nil, nil]
    private let metrics = PageMetrics()
    private var drag: CGFloat = 0
    private var dragStart: CGFloat = 0
    // A swipe that starts on a button (Share sits right where thumbs start) mustn't also press it:
    // the buttons ignore presses during a swipe and just after one, as on the web.
    private var swiping = false
    private var swipeEnded: CFTimeInterval = 0
    private var buttonsReady: Bool { !swiping && CACurrentMediaTime() - swipeEnded > 0.3 }
    private var travel = 0
    private let haptic = UIImpactFeedbackGenerator(style: .light)
    /// Only the feed on screen drives the shared background (not one sliding away).
    var active = false

    private var settleLink: CADisplayLink?
    private var settleFrom: CGFloat = 0
    private var settleTo: CGFloat = 0
    private var settleDir = 0
    private var settleStart: CFTimeInterval = 0
    private var settleDuration: Double = 0

    private var introLink: CADisplayLink?
    private var introStart: CFTimeInterval = 0

    init(source: FeedSource, startKey: Int, colors: FeedColors, bottomInset: CGFloat, backdrop: Backdrop,
         likes: Likes, light: Bool, onLikes: @escaping () -> Void,
         onPageChanged: @escaping (Int) -> Void, onShare: @escaping (Int) -> Void, onContext: @escaping (Int) -> Void,
         onOpenVerse: @escaping (Int) -> Void, myNotes: MyNotes, onWrite: @escaping (Int, String, CGRect) -> Void) {
        self.source = source
        self.myNotes = myNotes
        self.onWrite = onWrite
        self.likes = likes
        self.light = light
        self.onLikes = onLikes
        self.colors = colors
        self.bottomInset = bottomInset
        self.backdrop = backdrop
        self.onPageChanged = onPageChanged
        self.onShare = onShare
        self.onContext = onContext
        self.onOpenVerse = onOpenVerse
        keys[1] = startKey
        super.init(nibName: nil, bundle: nil)
    }

    @MainActor required dynamic init?(coder: NSCoder) { fatalError("not used") }

    deinit {
        if let o = noteObserver { NotificationCenter.default.removeObserver(o) }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        // A note's card closed: every page showing that verse shows whether it has a note now.
        noteObserver = NotificationCenter.default.addObserver(forName: MyNotes.closed, object: nil, queue: .main) { [weak self] n in
            guard let self, let id = n.object as? Int else { return }
            for pc in self.pages.compactMap({ $0 }) where Likes.id(self.source.bible, pc.model.verseIndex) == id {
                pc.model.hasNote = self.myNotes.has(id)
                pc.model.writing = false
            }
        }
        view.clipsToBounds = true
        keys[0] = keys[1].flatMap { source.prev($0) }
        keys[2] = keys[1].flatMap { source.next($0) }
        for k in 0..<3 { bind(k) }
        pages[1]?.model.progress = UIAccessibility.isReduceMotionEnabled ? 1 : 0
        let pan = UIPanGestureRecognizer(target: self, action: #selector(panned(_:)))
        pan.delegate = self
        view.addGestureRecognizer(pan)
        // Double tap to like. It doesn't hold back single taps, so the buttons answer at once.
        let double = UITapGestureRecognizer(target: self, action: #selector(doubleTapped(_:)))
        double.numberOfTapsRequired = 2
        double.delaysTouchesEnded = false
        double.cancelsTouchesInView = false
        double.delegate = self
        view.addGestureRecognizer(double)
        // Holding a verse still opens its notes, as the info button does.
        let hold = UILongPressGestureRecognizer(target: self, action: #selector(held(_:)))
        hold.minimumPressDuration = 0.45
        hold.cancelsTouchesInView = true
        hold.delegate = self
        view.addGestureRecognizer(hold)
        haptic.prepare()
        backdrop.startSegment()
        if let k = keys[1] { backdrop.animate(to: Palettes.forVerse(source.verse(k))) }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        active = true
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        active = true
        playIntro()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        active = false
        stopIntro()
        settleLink?.invalidate()
        settleLink = nil
    }

    override func viewSafeAreaInsetsDidChange() {
        super.viewSafeAreaInsetsDidChange()
        if metrics.top != view.safeAreaInsets.top { metrics.top = view.safeAreaInsets.top }
        if metrics.bottom != view.safeAreaInsets.bottom { metrics.bottom = view.safeAreaInsets.bottom }
        layoutEdgeFade()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        for pc in pages.compactMap({ $0 }) { pc.view.bounds = CGRect(origin: .zero, size: view.bounds.size) }
        layoutPages()
        layoutEdgeFade()
    }

    /// Verses and their boxes dissolve as they slide toward the top of the screen, instead of being
    /// cut off by its edge.
    private let edgeFade = CAGradientLayer()

    private func layoutEdgeFade() {
        let h = view.bounds.height
        guard h > 0 else { return }
        let top = view.safeAreaInsets.top
        // A resting page never reaches this band (its padding keeps the box below top + 64), so only
        // moving content fades. At the bottom it passes under the frosted bar instead.
        let stops: [CGFloat] = [top - 6, top + 60]
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        edgeFade.frame = view.bounds
        edgeFade.colors = [UIColor.clear.cgColor, UIColor.black.cgColor]
        edgeFade.locations = stops.map { NSNumber(value: Double(max(0, min(1, $0 / h)))) }
        if view.layer.mask !== edgeFade { view.layer.mask = edgeFade }
        CATransaction.commit()
    }

    // MARK: pages

    private func makePage(_ key: Int) -> PageController {
        let model = PageModel(key: key, source: source, progress: 0)
        let v = model.verseIndex
        model.liked = likes.has(source.bible, v)
        let noteId = Likes.id(source.bible, v)
        model.hasNote = myNotes.has(noteId)
        return PageController(model: model, metrics: metrics, colors: colors,
                              showContext: source.mode == .shuffle || source.mode == .saved || source.mode == .topic,
                              showWrite: source.mode != .shuffle && source.mode != .saved && source.mode != .topic,
                              bottomInset: bottomInset, light: light,
                              onShare: { [weak self] in
                                  guard let self, self.buttonsReady else { return }
                                  self.onShare(v)
                              },
                              onContext: { [weak self] in
                                  guard let self, self.buttonsReady else { return }
                                  self.onContext(v)
                              },
                              onLike: { [weak self, weak model] in
                                  guard let self, let model, self.buttonsReady else { return }
                                  if !model.liked { self.likeHaptic.impactOccurred(intensity: 0.6) }
                                  self.setLiked(v, !model.liked)
                              },
                              onDoubleTap: { [weak self, weak model] in
                                  guard let self, let model, model.progress > 0.9 else { return }
                                  self.likeHaptic.impactOccurred()
                                  if !UIAccessibility.isReduceMotionEnabled {
                                      self.popCount += 1
                                      model.pops.append(self.popCount)
                                  }
                                  self.setLiked(v, true) // like TikTok: a double tap only ever likes
                              },
                              onInfo: { [weak self, weak model] in
                                  guard let self, let model, self.buttonsReady else { return }
                                  self.toggleNotes(model)
                              },
                              onWrite: { [weak self, weak model] in
                                  guard let self, let model, self.buttonsReady else { return }
                                  if model.notesOpen { self.toggleNotes(model) }
                                  model.writing = true
                                  self.onWrite(noteId, model.ref, model.writeFrame)
                              },
                              onCompare: { [weak self, weak model] in
                                  guard let self, let model, self.buttonsReady else { return }
                                  self.onCompare?(v, model.compareFrame)
                              },
                              onLink: { [weak self] url in
                                  guard let self, let i = Notes.verse(url, in: self.source.bible) else { return }
                                  self.onOpenVerse(i)
                              })
    }

    /// Opens a verse's notes (loading them the first time), or closes them.
    private func toggleNotes(_ model: PageModel) {
        let quick = UIAccessibility.isReduceMotionEnabled
        if model.notesOpen { // fold them away, then let them go
            withAnimation(quick ? nil : .easeIn(duration: 0.26)) { model.notesOpen = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak model] in
                if let model, !model.notesOpen { model.notes = nil }
            }
            return
        }
        if model.notes != nil { // tapped again while folding: unfold
            withAnimation(quick ? nil : .timingCurve(0.3, 0, 0.1, 1, duration: 0.42)) { model.notesOpen = true }
            return
        }
        // The button fills in at once; the notes follow as soon as they're read (a tap again meanwhile cancels).
        for pc in pages.compactMap({ $0 }) where pc.model !== model && (pc.model.notes != nil || pc.model.notesOpen) {
            pc.model.notesOpen = false
            pc.model.notes = nil
        }
        model.notesOpen = true
        let bible = source.bible, v = model.verseIndex
        DispatchQueue.global(qos: .userInitiated).async {
            let r = Notes.load(codes: bible.codes).of(bible, v)
            DispatchQueue.main.async { [weak self, weak model] in
                guard let self, let model, model.notesOpen, model.notes == nil,
                      self.pages.contains(where: { $0?.model === model }) else { return } // moved on meanwhile
                model.notes = r // the panel unfolds itself once it has measured the notes
            }
        }
    }

    /// Likes or un-likes a verse; every page showing it follows (a long verse can fill several).
    private func setLiked(_ verse: Int, _ on: Bool) {
        let id = Likes.id(source.bible, verse)
        if on { likes.add(id, time: Likes.now) } else { likes.remove(id) }
        for pc in pages.compactMap({ $0 }) where pc.model.verseIndex == verse { pc.model.liked = on }
        if source.mode == .shuffle {
            onLikes() // what comes next may be different now
            refreshNext()
        }
    }

    /// The page after this one may be another by now. Does nothing while it's partly on screen.
    private func refreshNext() {
        guard drag == 0, settleLink == nil else { return }
        keys[2] = keys[1].flatMap { source.next($0) }
        bind(2)
        layoutPages()
    }

    private func bind(_ k: Int) {
        if let old = pages[k] {
            old.willMove(toParent: nil)
            old.view.removeFromSuperview()
            old.removeFromParent()
            pages[k] = nil
        }
        guard let key = keys[k] else { return }
        let pc = makePage(key)
        addChild(pc)
        pc.view.frame = view.bounds
        view.addSubview(pc.view)
        pc.didMove(toParent: self)
        pages[k] = pc
    }

    /// Positions the three pages, sets each page's arrival progress from its distance to the
    /// centre, and blends the background toward the page being revealed.
    private func layoutPages() {
        let h = view.bounds.height
        guard h > 0 else { return }
        for k in 0..<3 {
            guard let pc = pages[k] else { continue }
            let y = CGFloat(k - 1) * h + drag
            pc.view.center = CGPoint(x: view.bounds.midX, y: view.bounds.midY + y)
            let o = Double(y / h)
            if !(k == 1 && (introLink != nil || arriving)) {
                let p = 1 - min(1, abs(o))
                if pc.model.progress != p { pc.model.progress = p } // pages that don't change aren't redrawn
            }
        }
        guard active, let cur = keys[1] else { return }
        let off = Double(-drag / h)
        let to: Int? = off > 0 ? keys[2] : (off < 0 ? keys[0] : nil)
        let from = Palettes.forVerse(source.verse(cur))
        let target = to.map { Palettes.forVerse(source.verse($0)) } ?? from
        backdrop.update(from: from, to: target, t: min(1, abs(off)), travel: Double(travel) + off)
    }

    // MARK: gestures

    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard let pan = g as? UIPanGestureRecognizer else { return true }
        // Notes that scroll take the swipes that start on them.
        if let m = pages[1]?.model, m.notesOpen, m.notesScroll, m.notesFrame.contains(pan.location(in: nil)) { return false }
        let v = pan.velocity(in: view)
        return abs(v.y) > abs(v.x)
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if g is UILongPressGestureRecognizer { // only on the verse, not its buttons or open notes
            guard let m = pages[1]?.model else { return false }
            let p = touch.location(in: nil)
            if m.compareFrame.insetBy(dx: -4, dy: -4).contains(p) { return false }
            if m.notes != nil, m.notesFrame.contains(p) { return false }
            return m.boxFrame.contains(p)
        }
        guard let tap = g as? UITapGestureRecognizer, tap.numberOfTapsRequired == 2 else { return true }
        // Not on the buttons (tapping one twice isn't a like), nor on open notes (their links).
        guard let m = pages[1]?.model else { return true }
        let p = touch.location(in: nil)
        if m.actsFrame.insetBy(dx: -6, dy: -6).contains(p) { return false }
        if m.notes != nil, m.notesFrame.contains(p) { return false }
        return true
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        g is UITapGestureRecognizer || other is UITapGestureRecognizer
            || g is UILongPressGestureRecognizer || other is UILongPressGestureRecognizer
    }

    @objc private func held(_ g: UILongPressGestureRecognizer) {
        guard g.state == .began, !swiping, let m = pages[1]?.model, m.progress > 0.9 else { return }
        // Opens the notes, or closes them if they're open (not while they're still loading).
        guard m.boxFrame.contains(g.location(in: nil)), !(m.notesOpen && m.notes == nil), buttonsReady else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        toggleNotes(m)
    }

    @objc private func doubleTapped(_ g: UITapGestureRecognizer) {
        guard g.state == .ended, let pc = pages[1] else { return } // onDoubleTap checks the page is at rest
        pc.rootView.onDoubleTap()
    }

    @objc private func panned(_ g: UIPanGestureRecognizer) {
        switch g.state {
        case .began:
            swiping = true
            finishSettle() // swiping again mid-animation chains straight on
            stopIntro()
            dragStart = drag
        case .changed:
            applyDrag(dragStart + g.translation(in: view).y)
        case .ended, .cancelled, .failed:
            swiping = false
            swipeEnded = CACurrentMediaTime()
            release(velocity: g.velocity(in: view).y)
        default:
            break
        }
    }

    private func applyDrag(_ target: CGFloat) {
        let h = view.bounds.height
        guard h > 0 else { return }
        var next = target
        let atStart = keys[0] == nil, atEnd = keys[2] == nil
        if (next > 0 && atStart) || (next < 0 && atEnd) {
            next = max(-h * 0.2, min(h * 0.2, next * 0.35)) // rubber band at the ends
        }
        drag = max(-h, min(h, next))
        layoutPages()
    }

    private func release(velocity vy: CGFloat) {
        let h = view.bounds.height
        var dir = 0
        if abs(vy) > FeedController.flingThreshold { dir = vy < 0 ? 1 : -1 } // flick up = next
        else if drag < -h * FeedController.distanceThreshold { dir = 1 }
        else if drag > h * FeedController.distanceThreshold { dir = -1 }
        if dir == 1 && drag > 0 { dir = 0 }
        if dir == -1 && drag < 0 { dir = 0 }
        if dir == 1 && keys[2] == nil { dir = 0 }
        if dir == -1 && keys[0] == nil { dir = 0 }
        if dir != 0 { // tick the moment you let go and the page is committed to turning
            haptic.impactOccurred()
            haptic.prepare()
        }
        settle(dir, speed: dir == 0 ? 0 : abs(vy))
    }

    /// Animates to the next (1), previous (-1) or back to the current (0) page, starting at the
    /// finger's speed so a flick carries straight on.
    private func settle(_ dir: Int, speed: CGFloat) {
        let h = view.bounds.height
        settleLink?.invalidate()
        settleLink = nil
        let to = -CGFloat(dir) * h
        let dist = abs(to - drag)
        if h <= 0 || dist < 1 {
            drag = to
            if dir != 0 { commit(dir) } else { layoutPages() }
            return
        }
        var t: Double
        if speed > 0 { t = 2 * FeedController.decelerate * Double(dist / speed) * FeedController.snap } // ~finger speed
        else { t = (0.11 + 0.09 * Double(dist / h)) * FeedController.snap }
        t = max(FeedController.minSettle, min(FeedController.maxSettle, t))
        settleFrom = drag
        settleTo = to
        settleDir = dir
        settleStart = CACurrentMediaTime()
        settleDuration = t
        let link = CADisplayLink(target: self, selector: #selector(settleStep))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        settleLink = link
    }

    @objc private func settleStep() {
        let t = min(1, (CACurrentMediaTime() - settleStart) / settleDuration)
        let eased = 1 - pow(1 - t, 2 * FeedController.decelerate)
        drag = settleFrom + (settleTo - settleFrom) * CGFloat(eased)
        layoutPages()
        if t >= 1 {
            settleLink?.invalidate()
            settleLink = nil
            if settleDir != 0 { commit(settleDir) }
        }
    }

    /// If a page is still settling, jump to where it was going so the next swipe starts fresh.
    private func finishSettle() {
        guard settleLink != nil else { return }
        settleLink?.invalidate()
        settleLink = nil
        drag = settleTo
        if settleDir != 0 { commit(settleDir) } else { layoutPages() }
    }

    private func commit(_ dir: Int) {
        if dir > 0 {
            if let old = pages[0] { old.willMove(toParent: nil); old.view.removeFromSuperview(); old.removeFromParent() }
            pages = [pages[1], pages[2], nil]
            keys = [keys[1], keys[2], keys[2].flatMap { source.next($0) }]
            travel += 1
            drag = 0
            bind(2)
        } else {
            if let old = pages[2] { old.willMove(toParent: nil); old.view.removeFromSuperview(); old.removeFromParent() }
            pages = [nil, pages[0], pages[1]]
            keys = [keys[1].flatMap { source.prev($0) }, keys[0], keys[1]]
            travel -= 1
            drag = 0
            bind(0)
        }
        layoutPages()
        if let k = keys[1] { onPageChanged(k) }
    }

    // MARK: intro

    /// Being swiped in from the side: the first page appears as it comes.
    private(set) var arriving = false

    func startArriving() {
        arriving = !UIAccessibility.isReduceMotionEnabled
    }

    func arrive(_ t: Double) {
        guard arriving else { return }
        pages[1]?.model.progress = t
        if t >= 1 { arriving = false }
    }

    /// When the feed opens, the first page arrives: box, then words, then buttons (0.55 s).
    private func playIntro() {
        guard introLink == nil, !arriving, !UIAccessibility.isReduceMotionEnabled,
              let pc = pages[1], pc.model.progress < 1 else { return }
        introStart = CACurrentMediaTime()
        let link = CADisplayLink(target: self, selector: #selector(introStep))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        introLink = link
    }

    @objc private func introStep() {
        let t = min(1, (CACurrentMediaTime() - introStart) / 0.55)
        pages[1]?.model.progress = t
        if t >= 1 { stopIntro() }
    }

    private func stopIntro() {
        introLink?.invalidate()
        introLink = nil
    }
}

struct FeedPager: UIViewControllerRepresentable {
    let session: FeedSession
    let colors: FeedColors
    let bottomInset: CGFloat
    let backdrop: Backdrop
    let likes: Likes
    let light: Bool
    let onLikes: () -> Void
    let onPageChanged: (Int) -> Void
    let onShare: (Int) -> Void
    let onContext: (Int) -> Void
    let onOpenVerse: (Int) -> Void
    let myNotes: MyNotes
    let onWrite: (Int, String, CGRect) -> Void
    let onMake: (FeedController) -> Void

    func makeUIViewController(context: Context) -> FeedController {
        let vc = FeedController(source: session.source, startKey: session.startKey, colors: colors, bottomInset: bottomInset,
                       backdrop: backdrop, likes: likes, light: light, onLikes: onLikes, onPageChanged: onPageChanged, onShare: onShare,
                       onContext: onContext, onOpenVerse: onOpenVerse, myNotes: myNotes, onWrite: onWrite)
        onMake(vc)
        return vc
    }

    func updateUIViewController(_ vc: FeedController, context: Context) {}

    static func dismantleUIViewController(_ vc: FeedController, coordinator: ()) {
        vc.active = false // a feed sliding away must not repaint the shared background
    }
}

// MARK: - Screen

struct FeedScreen: View {
    @EnvironmentObject var app: AppState
    @StateObject private var session: FeedSession
    private let mode: FeedMode
    private let layer: UUID

    init(app: AppState, bible: Bible, mode: FeedMode, start: Int, layer: UUID) {
        self.mode = mode
        self.layer = layer
        // Text width inside the verse box: screen minus the box's margins (18) and padding (22).
        let width = UIScreen.main.bounds.width - 2 * 18 - 2 * 22
        _session = StateObject(wrappedValue: FeedSession(app: app, bible: bible, mode: mode, start: start, textWidth: width))
    }

    var body: some View {
        let colors = app.feed
        FeedPager(session: session, colors: colors, bottomInset: BottomBar.contentInset + 8, backdrop: app.backdrop,
                  likes: app.likes, light: app.theme.isLight,
                  onLikes: { session.source.shuffle?.setLikes(app.learnedFrom(session.source.bible)) },
                  onPageChanged: { key in
                      let d = app.defaults
                      d.set(FeedSource.seq(key), forKey: mode.posKey)
                      d.set(FeedSource.part(key), forKey: mode.partKey)
                      if let s = session.source.shuffle {
                          s.reached(FeedSource.seq(key))
                          app.saveShuffle(session.source.bible, FeedSource.seq(key))
                      }
                      session.counterVerse = session.source.verse(key)
                      app.feedShows(session.counterVerse, layer: layer)
                      if layer == app.screenID {
                          app.tracker.mark(session.source.bible, session.counterVerse)
                          if FeedSource.part(key) == 0 { app.topicViews.saw(session.source.bible, session.counterVerse) }
                      }
                  },
                  onShare: { app.share($0) },
                  onContext: { v in app.go(.feed(.read, v), from: mode.isList ? .trailing : .leading) },
                  onOpenVerse: { v in app.openLinked(v) },
                  myNotes: app.myNotes,
                  onWrite: { id, ref, from in app.openNote(id, ref: ref, from: from) },
                  onMake: { vc in
                      vc.onCompare = { v, from in app.openCompare(v, from: from) }
                      guard layer == app.beside?.id else { return }
                      vc.startArriving()
                      app.besideFeed = vc
                  })
            .ignoresSafeArea()
            .onAppear {
                // A verse counts as read once it's on screen; not while the feed is only peeked at in a swipe.
                if layer == app.screenID {
                    app.tracker.mark(session.source.bible, session.counterVerse)
                    app.topicViews.saw(session.source.bible, session.counterVerse)
                }
                if layer == app.screenID, app.counterVerse == nil {
                    // Arriving from another tab: the counter slides in with the feed.
                    withAnimation(AppState.slide) { app.counterVerse = session.counterVerse }
                } else {
                    app.feedShows(session.counterVerse, layer: layer) // feed to feed: it stays put
                }
            }
    }
}

/// "verse x/N" in a glass pill, fixed at the top while the verses scroll past. The number changes
/// in place (no fade, so it never flickers) and the pill is sized for the chapter's widest number.
struct VerseCounter: View {
    let bible: Bible
    let verseIndex: Int
    let colors: FeedColors
    let light: Bool

    var body: some View {
        let last = bible.lastVerseNumber(bible.book[verseIndex], bible.chapter[verseIndex])
        let widest = "verse " + String(String(last).map { _ in Character("8") }) + "/\(last)"
        ZStack {
            Text(widest).hidden()
            Text("verse \(bible.verse[verseIndex])/\(last)")
                .contentTransition(.identity)
        }
        .font(.app(size: 14, weight: .bold).monospacedDigit())
        .foregroundStyle(colors.text)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Capsule().fill(.ultraThinMaterial))
        .overlay(Capsule().stroke(light ? Color.black.opacity(0.08) : Color.white.opacity(0.12), lineWidth: 1))
        .environment(\.colorScheme, light ? .light : .dark)
        .transaction { $0.animation = nil }
    }
}

extension View {
    /// Fades, lifts and pops a view in after `delay` once `shown` turns true.
    func popIn(_ shown: Bool, delay: Double) -> some View {
        self
            .opacity(shown ? 1 : 0)
            .scaleEffect(shown ? 1 : 0.94)
            .offset(y: shown ? 0 : 12)
            .animation(.easeOut(duration: 0.2).delay(delay), value: shown)
    }
}

/// Quick press-down-and-spring-back on tap.
struct BounceStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.5), value: configuration.isPressed)
    }
}
