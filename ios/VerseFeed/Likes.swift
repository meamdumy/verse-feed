import SwiftUI
import UniformTypeIdentifiers

/// The verses you've liked. Kept by book, chapter and verse (not by position in a translation), so
/// the list survives switching between translations, along with when each one was saved.
final class Likes: ObservableObject {
    static let maxFileBytes = 8 << 20
    private static let maxVerses = 31_200

    @Published private(set) var saved: [Int: Int64] = [:] // verse id -> time saved (ms)
    private let defaults: UserDefaults?

    /// `defaults` nil keeps the list in memory only (used by the self-test).
    init(defaults: UserDefaults?) {
        self.defaults = defaults
        for part in (defaults?.string(forKey: "likes") ?? "").split(separator: ";") {
            let kv = part.split(separator: "=")
            if kv.count == 2, let k = Int(kv[0]), let t = Int64(kv[1]) { saved[k] = t }
        }
    }

    static func id(_ book: Int, _ chapter: Int, _ verse: Int) -> Int { (book << 16) | (chapter << 8) | verse }
    static func id(_ b: Bible, _ i: Int) -> Int { id(b.book[i], b.chapter[i], b.verse[i]) }

    static func ref(_ id: Int) -> String {
        let book = id >> 16
        let name: String = book == Bible.psalms ? "Psalm" : Bible.names[book]
        let chapter: Int = (id >> 8) & 0xFF, verse: Int = id & 0xFF
        return "\(name) \(chapter):\(verse)"
    }

    /// Index of a saved verse in this translation, or nil where the translation leaves it out.
    static func index(_ b: Bible, _ id: Int) -> Int? { b.indexOf(id >> 16, (id >> 8) & 0xFF, id & 0xFF) }

    static var now: Int64 { Int64(Date().timeIntervalSince1970 * 1000) }

    var count: Int { saved.count }

    func has(_ b: Bible, _ i: Int) -> Bool { saved[Likes.id(b, i)] != nil }

    func add(_ id: Int, time: Int64) {
        guard saved[id] == nil else { return }
        saved[id] = time
        store()
    }

    func remove(_ id: Int) {
        if saved.removeValue(forKey: id) != nil { store() }
    }

    /// Verse ids, most recently saved first.
    var newestFirst: [Int] {
        saved.keys.sorted { x, y in
            let a = saved[x] ?? 0, b = saved[y] ?? 0
            return a != b ? a > b : x < y
        }
    }

    private func store() {
        defaults?.set(saved.map { "\($0.key)=\($0.value)" }.joined(separator: ";"), forKey: "likes")
    }

    // MARK: export and import

    /// The list as a file, newest first. The same format on Android, iPhone and the web.
    func export() -> Data {
        var verses: [[String: Any]] = []
        for id in newestFirst {
            var v: [String: Any] = [:]
            v["ref"] = Likes.ref(id)
            v["book"] = (id >> 16) + 1
            v["chapter"] = (id >> 8) & 0xFF
            v["verse"] = id & 0xFF
            v["saved"] = saved[id] ?? 0
            verses.append(v)
        }
        let o: [String: Any] = ["app": "Verse Feed", "type": "saved-verses", "version": 1, "verses": verses]
        return (try? JSONSerialization.data(withJSONObject: o, options: [.prettyPrinted, .sortedKeys])) ?? Data()
    }

    /// Highest verse number a chapter has in either translation (they differ only in Romans 14 and 16).
    static func lastVerse(_ b: Bible, _ book: Int, _ ch: Int) -> Int {
        let last = b.lastVerseNumber(book, ch)
        return book == 44 ? max(last, ch == 14 ? 26 : ch == 16 ? 27 : 0) : last
    }

    /// Adds the verses in an exported file to the list; nothing already saved is lost or changed.
    /// Returns how many were added and already there, or nil if this isn't a saved-verses file.
    func importFile(_ data: Data, _ b: Bible, now: Int64) -> (added: Int, had: Int)? {
        guard let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              o["type"] as? String == "saved-verses", let verses = o["verses"] as? [Any] else { return nil }
        var added = 0, had = 0
        var all = saved
        for item in verses {
            guard all.count < Likes.maxVerses, let v = item as? [String: Any],
                  let n = v["book"] as? Int, let ch = v["chapter"] as? Int, let vs = v["verse"] as? Int else { continue }
            let book = n - 1
            guard book >= 0, book < Bible.names.count, ch >= 1, ch <= b.chapterCount(book),
                  vs >= 1, vs <= Likes.lastVerse(b, book, ch) else { continue }
            let id = Likes.id(book, ch, vs)
            if all[id] != nil { had += 1; continue }
            let t = (v["saved"] as? NSNumber)?.int64Value ?? 0
            all[id] = t > 0 && t <= now ? t : now
            added += 1
        }
        if added > 0 {
            saved = all
            store()
        }
        return (added, had)
    }

    #if DEBUG
    /// Checks import, export and validation against known files (run by the UI tests).
    static func selfTest(_ b: Bible) -> String {
        func data(_ s: String) -> Data { Data(s.utf8) }
        let l = Likes(defaults: nil), now: Int64 = 1_800_000_000_000
        for v in 1...4 { l.add(id(0, 1, v), time: 1_700_000_000_000 + Int64(v)) }
        guard l.newestFirst == [4, 3, 2, 1].map({ id(0, 1, $0) }) else { return "order" }
        guard l.importFile(data("hello"), b, now: now) == nil else { return "not json" }
        guard l.importFile(data("{\"type\":\"other\",\"verses\":[]}"), b, now: now) == nil else { return "other json" }
        let mix = "{\"type\":\"saved-verses\",\"version\":1,\"verses\":[{\"book\":43,\"chapter\":3,\"verse\":16,\"saved\":1700000000000},{\"book\":1,\"chapter\":1,\"verse\":1,\"saved\":1},{\"book\":99,\"chapter\":1,\"verse\":1},{\"book\":1,\"chapter\":51,\"verse\":1},{\"book\":19,\"chapter\":119,\"verse\":177},{\"book\":\"x\"},7,null,{\"book\":45,\"chapter\":16,\"verse\":27},{\"book\":66,\"chapter\":22,\"verse\":21,\"saved\":99999999999999}]}"
        guard let r = l.importFile(data(mix), b, now: now), r.added == 3, r.had == 1, l.count == 7 else { return "mix \(l.count)" }
        guard l.saved[id(65, 22, 21)] == now, l.saved[id(0, 1, 1)] == 1_700_000_000_001 else { return "times" }
        let copy = Likes(defaults: nil)
        guard let c = copy.importFile(l.export(), b, now: now), c.added == 7, copy.saved == l.saved else { return "round trip" }
        guard let again = copy.importFile(l.export(), b, now: now), again.added == 0, again.had == 7 else { return "again" }
        let o = (try? JSONSerialization.jsonObject(with: l.export())) as? [String: Any]
        let list = (o?["verses"] as? [[String: Any]]) ?? []
        let first = list.first { ($0["ref"] as? String) == "Genesis 1:1" }
        guard (o?["app"] as? String) == "Verse Feed", list.count == 7, (first?["book"] as? Int) == 1,
              (list.last?["ref"] as? String) == "John 3:16" else { return "format" }
        // A topic's random order: the same as Android's and the web's for the same seed.
        let forty = (0..<40).map { $0 * 3 }
        guard AppState.seededShuffle(forty, seed: 1) == [63, 78, 36, 51, 45, 87, 54, 57, 66, 84, 117, 99, 6, 12, 96, 105, 21, 114, 72, 15,
                                                        48, 24, 3, 33, 81, 18, 30, 9, 42, 93, 90, 39, 69, 111, 27, 102, 108, 60, 0, 75],
              AppState.seededShuffle(forty, seed: -123456789) == [0, 18, 93, 30, 36, 54, 78, 27, 21, 66, 39, 63, 108, 90, 87, 15, 117, 114, 81, 48,
                                                                  57, 69, 12, 9, 99, 75, 105, 24, 6, 42, 84, 45, 51, 72, 102, 60, 3, 96, 33, 111]
        else { return "topic shuffle" }
        return "ok"
    }
    #endif
}

/// The exported file.
struct LikesFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data

    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

// MARK: - The heart

/// The Material "favorite" shape on a 24-unit grid.
struct HeartShape: Shape {
    func path(in r: CGRect) -> Path {
        let u = min(r.width, r.height) / 24
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.midX + (x - 12) * u, y: r.midY + (y - 12) * u) }
        var h = Path()
        h.move(to: p(12, 21.35))
        h.addLine(to: p(10.55, 20.03))
        h.addCurve(to: p(2, 8.5), control1: p(5.4, 15.36), control2: p(2, 12.28))
        h.addCurve(to: p(7.5, 3), control1: p(2, 5.42), control2: p(4.42, 3))
        h.addCurve(to: p(12, 5.09), control1: p(9.24, 3), control2: p(10.91, 3.81))
        h.addCurve(to: p(16.5, 3), control1: p(13.09, 3.81), control2: p(14.76, 3))
        h.addCurve(to: p(22, 8.5), control1: p(19.58, 3), control2: p(22, 5.42))
        h.addCurve(to: p(13.45, 20.04), control1: p(22, 12.28), control2: p(18.6, 15.36))
        h.closeSubpath()
        return h
    }
}

/// An outline that fills in solid: liking springs the heart in, un-liking lets it shrink away.
struct HeartIcon: View {
    let on: Bool
    let size: CGFloat
    let color: Color

    var body: some View {
        ZStack {
            HeartShape()
                .stroke(color, style: StrokeStyle(lineWidth: size * 1.9 / 24, lineJoin: .round))
                .scaleEffect(0.91)
                .opacity(on ? 0 : 1)
            HeartShape()
                .fill(color)
                .scaleEffect(on ? 1 : 0.001)
        }
        .frame(width: size, height: size)
        .animation(UIAccessibility.isReduceMotionEnabled ? nil
            : on ? .spring(response: 0.34, dampingFraction: 0.48) : .easeOut(duration: 0.2), value: on)
    }
}

/// The double-tap heart: a pane of the same glass as the verse box springs up at the box's upper
/// right corner, leaning a little, then floats up and fades.
struct PopHeart: View {
    let light: Bool
    let lean: Double
    let onDone: () -> Void
    @State private var start = Date.now

    private static let total: Double = 0.9, hold: Double = 0.5, rise: Double = 0.3

    private var glass: some View {
        let fill: [Color] = light ? [Color.white.opacity(0.95), Color.white.opacity(0.8)]
                                  : [Color.white.opacity(0.45), Color.white.opacity(0.25)]
        let edge: [Color] = light ? [Color.black.opacity(0.2), Color.black.opacity(0.15)]
                                  : [Color.white.opacity(0.8), Color.white.opacity(0.4)]
        return HeartShape()
            .fill(LinearGradient(colors: fill, startPoint: .top, endPoint: .bottom))
            .overlay(HeartShape().stroke(LinearGradient(colors: edge, startPoint: .top, endPoint: .bottom), lineWidth: 1.6))
    }

    var body: some View {
        TimelineView(.animation) { ctx in
            let t = max(0, ctx.date.timeIntervalSince(start))
            let out: Double = clamp01((t - PopHeart.hold) / (PopHeart.total - PopHeart.hold))
            let away: Double = out * out
            let k: Double = clamp01(t / PopHeart.rise) - 1
            let spring: Double = k * k * (3.6 * k + 2.6) + 1 // overshoot, as on Android
            let scale: Double = (0.35 + 0.65 * spring) * (1 + 0.3 * away)
            let turn: Double = lean * (1 - 0.4 * away)
            let alpha: Double = min(clamp01(t / 0.06), 1 - out)
            glass
                .frame(width: 76, height: 76)
                .scaleEffect(scale)
                .rotationEffect(.degrees(turn))
                .offset(y: -64 * away)
                .opacity(alpha)
        }
        .frame(width: 76, height: 76)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            start = .now
            DispatchQueue.main.asyncAfter(deadline: .now() + PopHeart.total, execute: onDone)
        }
    }
}

// MARK: - Saved verses

/// The list of liked verses, newest first, with export and import.
struct SavedScreen: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var likes: Likes
    let bible: Bible
    @State private var ids: [Int] = []
    @State private var times: [Int: Int64] = [:] // as the list opened, for undo
    @State private var shown = false
    @State private var top: Int?
    @State private var exporting = false
    @State private var importing = false
    @State private var file = LikesFile(data: Data())

    /// The saved verses the search lets through (all of them when it's empty).
    private var matching: [Int] {
        let needle = RefSearch.normalize(app.savedQuery.trimmingCharacters(in: .whitespaces))
        guard !needle.isEmpty else { return ids }
        return ids.filter { id in
            RefSearch.normalize(Likes.ref(id)).contains(needle)
                || (Likes.index(bible, id).map { RefSearch.normalize(bible.text[$0]).contains(needle) } ?? false)
        }
    }

    var body: some View {
        let c = app.ui
        let rows = matching
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 8) {
                BrowseHeader(title: "Saved verses", subtitle: ids.isEmpty ? "Verses you like are kept here" : Likes.countText(ids.count), showBack: true)
                    .id(-2)
                HStack(spacing: 8) {
                    if !ids.isEmpty {
                        pill("Export") {
                            file = LikesFile(data: likes.export())
                            exporting = true
                        }
                    }
                    pill("Import") { importing = true }
                }
                .padding(.horizontal, 4)
                .popIn(shown, delay: 0.07)
                .id(-1)
                if !ids.isEmpty {
                    // Its own search: a verse's words or its reference.
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass").foregroundStyle(c.subtext)
                        TextField("", text: $app.savedQuery, prompt: Text("Search your saved verses").foregroundStyle(c.subtext))
                            .font(.app(size: 16))
                            .foregroundStyle(c.text)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                            .submitLabel(.search)
                            .accessibilityIdentifier("SavedSearch")
                        if !app.savedQuery.isEmpty {
                            Button { app.savedQuery = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(c.subtext) }
                                .accessibilityLabel("Clear")
                        }
                    }
                    .padding(.horizontal, 14).padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(c.surface))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(c.stroke, lineWidth: 1))
                    .popIn(shown, delay: 0.09)
                    .id(-3)
                    if rows.isEmpty {
                        Text("No saved verses match").font(.app(size: 13)).foregroundStyle(c.subtext).padding(.leading, 4).padding(.top, 4)
                    }
                }
                if ids.isEmpty {
                    VStack(spacing: 4) {
                        HeartIcon(on: false, size: 56, color: c.subtext).padding(.bottom, 12)
                        Text("No saved verses yet").font(.app(size: 17, weight: .bold)).foregroundStyle(c.text)
                        Text("Double-tap a verse while you read, or tap its heart.")
                            .font(.app(size: 14)).foregroundStyle(c.subtext).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 24).padding(.top, 72)
                    .popIn(shown, delay: 0.11)
                }
                ForEach(Array(rows.enumerated()), id: \.element) { i, id in
                    row(id)
                        .popIn(shown || i >= 12, delay: 0.11 + Double(min(i, 12)) * 0.024)
                        .id(id)
                }
            }
            .scrollTargetLayout()
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, BottomBar.contentInset + 16)
        }
        .scrollPosition(id: $top, anchor: .top)
        .scrollIndicators(.hidden)
        .onAppear {
            reload()
            if let at = app.savedTop { // back from a verse: the same spot, already in place
                app.savedTop = nil
                shown = true
                DispatchQueue.main.async { top = at }
            } else {
                DispatchQueue.main.async { shown = true }
            }
        }
        .fileExporter(isPresented: $exporting, document: file, contentType: .json, defaultFilename: "verse-feed-saved-\(SavedScreen.day())") { r in
            switch r {
            case .success: app.say("Exported \(SavedScreen.verses(likes.count))")
            case .failure: app.say("Couldn\u{2019}t save the file")
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json, .plainText, .data]) { r in
            if case .success(let url) = r { load(url) }
        }
    }

    private func reload() {
        ids = likes.newestFirst
        times = likes.saved
        app.savedOrder = app.savedIndexes(bible)
    }

    private func load(_ url: URL) {
        DispatchQueue.global(qos: .userInitiated).async {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
            var data = size <= Likes.maxFileBytes ? try? Data(contentsOf: url) : nil
            if let d = data, d.starts(with: [0xEF, 0xBB, 0xBF]) { data = d.dropFirst(3).withUnsafeBytes { Data($0) } }
            DispatchQueue.main.async {
                guard let d = data, let r = likes.importFile(d, bible, now: Likes.now) else {
                    app.say("That isn\u{2019}t a Verse Feed saved-verses file")
                    return
                }
                if r.added == 0 {
                    app.say(r.had == 0 ? "No verses in that file" : "Already saved: \(SavedScreen.verses(r.had))")
                } else {
                    app.say("Added \(SavedScreen.verses(r.added))" + (r.had > 0 ? ", \(r.had) already saved" : ""))
                    withAnimation(.easeOut(duration: 0.25)) { reload() }
                }
            }
        }
    }

    private func row(_ id: Int) -> some View {
        let c = app.ui
        let index = Likes.index(bible, id)
        let on = likes.saved[id] != nil
        return HStack(spacing: 0) {
            Button {
                guard let index, let at = app.savedOrder.firstIndex(of: index) else { return }
                app.savedTop = top ?? -2
                app.go(.feed(.saved, at), from: .trailing)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Likes.ref(id)).font(.app(size: 16, weight: .bold)).foregroundStyle(c.text)
                    Text(index.map { bible.text[$0] } ?? "Not in the \(bible.translation.title)")
                        .font(.app(size: 14)).foregroundStyle(c.subtext)
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                }
                .opacity(on ? 1 : 0.45)
                .animation(.easeOut(duration: 0.2), value: on)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12).padding(.leading, 16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            // Un-liking here keeps the row in place (dimmed) until you leave, so a slip is one tap to undo.
            Button {
                if on { likes.remove(id) } else { likes.add(id, time: times[id] ?? Likes.now) }
                app.savedOrder = app.savedIndexes(bible)
            } label: {
                HeartIcon(on: on, size: 22, color: c.text).frame(width: 48, height: 48).contentShape(Rectangle())
            }
            .buttonStyle(BounceStyle())
            .accessibilityLabel((on ? "Unlike " : "Like ") + Likes.ref(id))
            .padding(.trailing, 6)
        }
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(c.surface))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(c.stroke, lineWidth: 1))
    }

    private func pill(_ label: String, action: @escaping () -> Void) -> some View {
        let c = app.ui
        return Button(action: action) {
            Text(label)
                .font(.app(size: 14, weight: .bold))
                .foregroundStyle(c.text)
                .padding(.horizontal, 16).padding(.vertical, 9)
                .background(Capsule().fill(c.surface))
                .overlay(Capsule().stroke(c.stroke, lineWidth: 1))
        }
        .buttonStyle(BounceStyle())
    }

    private static func verses(_ n: Int) -> String { n == 1 ? "1 verse" : "\(n) verses" }

    private static func day() -> String {
        let d = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: .now)
        return String(format: "%04d-%02d-%02d", d.year ?? 0, d.month ?? 0, d.day ?? 0)
    }
}

extension Likes {
    static func countText(_ n: Int) -> String { n == 1 ? "1 verse" : "\(n.formatted()) verses" }
}
