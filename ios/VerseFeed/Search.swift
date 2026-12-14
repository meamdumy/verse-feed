import SwiftUI

/// What the search is narrowed to. Each kind lets any of its choices through; the kinds all have to agree.
final class SearchFilter: ObservableObject {
    @Published var only: Set<String> = [] // "saved", "notes"
    @Published var testament: Set<Int> = [] // 0 Old, 1 New
    @Published var topics: Set<Int> = []
    @Published var speakers: Set<Int> = []

    var count: Int { only.count + testament.count + topics.count + speakers.count }

    func clear() {
        only = []
        testament = []
        topics = []
        speakers = []
    }

    /// Which verses the filter lets through, or nil when nothing is filtered.
    func mask(_ b: Bible, saved: [Int], notes: [Int]) -> [Bool]? {
        guard count > 0 else { return nil }
        let n = b.count, t = b.tags
        var mask = [Bool](repeating: true, count: n)
        func keep(_ fill: (inout [Bool]) -> Void) {
            var m = [Bool](repeating: false, count: n)
            fill(&m)
            for i in 0..<n where !m[i] { mask[i] = false }
        }
        if !only.isEmpty {
            keep { m in
                if only.contains("saved") { for i in saved { m[i] = true } }
                if only.contains("notes") { for i in notes { m[i] = true } }
            }
        }
        if testament.count == 1, let w = testament.first {
            keep { m in for i in t.lists[t.oldTestament + w] { m[Int(i)] = true } }
        }
        for set in [topics, speakers] where !set.isEmpty {
            keep { m in for tag in set { for i in t.lists[tag] { m[Int(i)] = true } } }
        }
        return mask
    }
}

/// One search result row.
private struct ResultRow: View {
    @EnvironmentObject var app: AppState
    let title: String
    let subtitle: AttributedString
    let lines: Int
    let action: () -> Void

    var body: some View {
        let c = app.ui
        Button(action: action) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.app(size: 16, weight: .bold)).foregroundStyle(c.text)
                if !subtitle.characters.isEmpty {
                    Text(subtitle).font(.app(size: 14)).foregroundStyle(c.subtext).lineLimit(lines)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(c.surface))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(c.stroke, lineWidth: 1))
        }
        .buttonStyle(BounceStyle())
        .transition(.opacity.combined(with: .offset(y: 8)))
    }
}

/// The search bar with its filter button (and, in the search over Home, Cancel).
struct SearchBar: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var filter: SearchFilter
    @Binding var query: String
    var focused: FocusState<Bool>.Binding
    var onCancel: (() -> Void)? = nil
    var onSubmit: () -> Void = {}

    var body: some View {
        let c = app.ui
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(c.subtext)
                TextField("", text: $query, prompt: Text("Search verses, notes, topics\u{2026}").foregroundStyle(c.subtext))
                    .font(.app(size: 16))
                    .foregroundStyle(c.text)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.search)
                    .focused(focused)
                    .onSubmit(onSubmit)
                    .accessibilityIdentifier("SearchField")
                if !query.isEmpty {
                    Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(c.subtext) }
                        .accessibilityLabel("Clear")
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(c.surface))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(c.stroke, lineWidth: 1))
            Button {
                focused.wrappedValue = false
                app.filterOpen = true
            } label: {
                Image(systemName: "line.3.horizontal.decrease")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(filter.count > 0 ? Color.white : c.text)
                    .frame(width: 46, height: 46)
                    .background {
                        if filter.count > 0 {
                            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Accent.gradient)
                        } else {
                            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(c.surface)
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(c.stroke, lineWidth: 1))
                        }
                    }
                    .overlay(alignment: .topTrailing) {
                        if filter.count > 0 {
                            Text("\(filter.count)")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Accent.a)
                                .padding(.horizontal, 5)
                                .frame(minWidth: 18, minHeight: 18)
                                .background(Capsule().fill(Color.white).shadow(color: .black.opacity(0.3), radius: 2, y: 1))
                                .offset(x: 4, y: -4)
                        }
                    }
            }
            .buttonStyle(BounceStyle())
            .accessibilityLabel(filter.count > 0 ? "Filter, \(filter.count) on" : "Filter")
            .accessibilityIdentifier("FilterButton")
            if let onCancel {
                Button("Cancel", action: onCancel)
                    .font(.app(size: 16, weight: .bold))
                    .foregroundStyle(c.text)
                    .padding(.leading, 2)
            }
        }
    }
}

/// The results under the bar: books and verse references, topics and speakers, your notes, your saved
/// verses and every verse whose words match, all narrowed by the filter.
struct SearchResults: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var filter: SearchFilter
    let bible: Bible
    let query: String
    var opened: () -> Void = {}

    @State private var verses: [Int] = []
    @State private var searching = false
    @State private var shown = 40
    @State private var gen = 0

    private var needle: String { RefSearch.normalize(query.trimmingCharacters(in: .whitespaces)) }

    var body: some View {
        let c = app.ui, q = query.trimmingCharacters(in: .whitespaces)
        let saved = app.savedIndexes(bible)
        let notes = app.myNotes.all.compactMap { n in Likes.index(bible, n.id).map { (n, $0) } }
        let mask = filter.mask(bible, saved: saved, notes: notes.map(\.1))
        LazyVStack(alignment: .leading, spacing: 8) {
            if !q.isEmpty && mask == nil {
                ForEach(RefSearch.references(bible, q)) { h in
                    ResultRow(title: h.title, subtitle: AttributedString(h.subtitle), lines: h.kind == .book ? 1 : 3) {
                        opened()
                        if h.kind == .book { app.openBook(h.book) } else { app.go(.feed(.read, h.index), from: .trailing) }
                    }
                }
                ForEach(tagHits, id: \.self) { t in
                    let tags = bible.tags
                    ResultRow(title: tags.names[t], subtitle: AttributedString((t < tags.messages ? "Topic" : "Speaker") + " \u{00B7} " + Likes.countText(tags.lists[t].count)), lines: 1) {
                        opened()
                        app.openTopic(t)
                    }
                }
            }
            let noteHits = notes.filter { hit in
                let n = hit.0, i = hit.1
                return (mask?[i] ?? true) && (q.isEmpty || RefSearch.normalize(n.text).contains(needle)
                    || RefSearch.normalize(Likes.ref(n.id)).contains(needle) || RefSearch.normalize(bible.text[i]).contains(needle))
            }
            if !noteHits.isEmpty && (mask == nil || filter.only.isEmpty || filter.only.contains("notes")) && (!q.isEmpty || filter.only.contains("notes")) {
                label("YOUR NOTES \u{00B7} \(noteHits.count)")
                ForEach(Array(noteHits.prefix(20)), id: \.1) { hit in
                    ResultRow(title: Likes.ref(hit.0.id), subtitle: highlight(hit.0.text.split(whereSeparator: \.isNewline).joined(separator: " "), c), lines: 3) {
                        open(hit.1)
                    }
                }
            }
            let savedHits = saved.filter { i in
                (mask?[i] ?? true) && (q.isEmpty || RefSearch.normalize(bible.text[i]).contains(needle) || RefSearch.normalize(bible.ref(i)).contains(needle))
            }
            if !savedHits.isEmpty && (mask == nil || filter.only.isEmpty || filter.only.contains("saved")) && (!q.isEmpty || filter.only.contains("saved")) {
                label("SAVED VERSES \u{00B7} \(savedHits.count)")
                ForEach(savedHits.prefix(20), id: \.self) { i in
                    ResultRow(title: bible.ref(i), subtitle: highlight(bible.text[i], c), lines: 3) { open(i) }
                }
            }
            if q.isEmpty || RefSearch.letterCount(needle) >= 3 || mask != nil {
                if searching {
                    Text(q.isEmpty ? "Finding verses\u{2026}" : "Searching verses\u{2026}").font(.app(size: 13)).foregroundStyle(c.subtext).padding(.top, 8)
                } else if !verses.isEmpty {
                    label("VERSES \u{00B7} \(verses.count.formatted()) \(verses.count == 1 ? "match" : "matches")")
                    ForEach(verses.prefix(shown), id: \.self) { i in
                        ResultRow(title: bible.ref(i), subtitle: highlight(bible.text[i], c), lines: 3) { open(i) }
                            .onAppear { if i == verses.prefix(shown).last, shown < verses.count { shown += 40 } }
                    }
                } else if !q.isEmpty || mask != nil {
                    Text("No matches").font(.app(size: 13)).foregroundStyle(c.subtext).padding(.top, 8)
                }
            }
        }
        .padding(.top, 10)
        .onAppear { run(mask) }
        .onChange(of: query) { _, _ in run(filter.mask(bible, saved: saved, notes: notes.map(\.1))) }
        .onReceive(filter.objectWillChange) { _ in
            DispatchQueue.main.async { run(filter.mask(bible, saved: saved, notes: notes.map(\.1))) }
        }
    }

    private var tagHits: [Int] {
        guard RefSearch.letterCount(needle) >= 2 else { return [] }
        let t = bible.tags
        return (0..<t.oldTestament).compactMap { k -> (Int, Int)? in
            let n = RefSearch.normalize(t.names[k])
            return n.contains(needle) ? (k, n.hasPrefix(needle) ? 0 : 1) : nil
        }
        .sorted { $0.1 != $1.1 ? $0.1 < $1.1 : t.lists[$0.0].count > t.lists[$1.0].count }
        .prefix(5).map(\.0)
    }

    private func label(_ s: String) -> some View {
        Text(s).font(.app(size: 12, weight: .bold)).tracking(0.9)
            .foregroundStyle(app.ui.subtext).padding(.top, 10).padding(.leading, 4)
    }

    private func open(_ i: Int) {
        opened()
        app.go(.feed(.read, i), from: .trailing)
    }

    private func run(_ mask: [Bool]?) {
        gen += 1
        let my = gen, n = needle, q = query.trimmingCharacters(in: .whitespaces), b = bible
        shown = 40
        guard (!q.isEmpty && RefSearch.letterCount(n) >= 3) || mask != nil else {
            verses = []
            searching = false
            return
        }
        searching = true
        DispatchQueue.main.asyncAfter(deadline: .now() + (q.isEmpty ? 0 : 0.2)) {
            guard my == gen else { return } // still typing
            DispatchQueue.global(qos: .userInitiated).async {
                var found: [Int] = []
                if q.isEmpty, let mask {
                    for i in 0..<mask.count where mask[i] { found.append(i) }
                } else {
                    let all = b.search(n, limit: .max).matches
                    found = mask.map { m in all.filter { m[$0] } } ?? all
                }
                DispatchQueue.main.async {
                    guard my == gen else { return }
                    withAnimation(.easeOut(duration: 0.2)) {
                        verses = found
                        searching = false
                    }
                }
            }
        }
    }

    /// Text with every occurrence of the search in bold.
    private func highlight(_ text: String, _ c: UIColors) -> AttributedString {
        var a = AttributedString(text)
        let norm = RefSearch.normalize(text), needle = needle
        guard norm.count == text.count, !needle.isEmpty else { return a }
        var start = norm.startIndex
        while let r = norm.range(of: needle, range: start..<norm.endIndex) {
            let lo = norm.distance(from: norm.startIndex, to: r.lowerBound)
            let len = norm.distance(from: r.lowerBound, to: r.upperBound)
            let s = a.index(a.startIndex, offsetByCharacters: lo)
            let e = a.index(s, offsetByCharacters: len)
            a[s..<e].font = .app(size: 14, weight: .bold)
            a[s..<e].foregroundColor = c.text
            start = r.upperBound
        }
        return a
    }
}

/// The filter, as a sheet of choices you can pick any number of.
struct FilterSheet: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var filter: SearchFilter
    let bible: Bible
    @State private var find = ""
    @State private var shown = false

    var body: some View {
        let c = app.ui, t = bible.tags
        let q = RefSearch.normalize(find.trimmingCharacters(in: .whitespaces))
        let match: (Int) -> Bool = { q.isEmpty || RefSearch.normalize(t.names[$0]).contains(q) }
        let top = app.topTopics(bible).map(\.tag).filter(match)
        let all = (0..<t.messages).sorted { t.names[$0].localizedCaseInsensitiveCompare(t.names[$1]) == .orderedAscending }.filter(match)
        let speakers = (t.messages..<t.oldTestament).sorted { t.lists[$0].count > t.lists[$1].count }.filter(match)
        ZStack(alignment: .bottom) {
            Color.black.opacity(shown ? 0.4 : 0)
                .ignoresSafeArea()
                .onTapGesture { close() }
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Filter").font(.app(size: 20, weight: .bold)).foregroundStyle(c.text)
                    Spacer()
                    if filter.count > 0 {
                        Button { filter.clear() } label: {
                            Text("Clear").font(.app(size: 14, weight: .bold)).foregroundStyle(c.text)
                                .padding(.horizontal, 16).padding(.vertical, 9)
                                .background(Capsule().fill(c.track))
                        }
                        .buttonStyle(BounceStyle())
                    }
                }
                .padding(.bottom, 12)
                TextField("", text: $find, prompt: Text("Find a topic, tag or speaker").foregroundStyle(c.subtext))
                    .font(.app(size: 15))
                    .foregroundStyle(c.text)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .padding(.horizontal, 14).padding(.vertical, 11)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(c.track))
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if q.isEmpty {
                            group("Show") {
                                Chip(label: "Saved verses", on: filter.only.contains("saved")) { toggle(&filter.only, "saved") }
                                Chip(label: "Your notes", on: filter.only.contains("notes")) { toggle(&filter.only, "notes") }
                            }
                            group("Testament") {
                                Chip(label: "Old Testament", on: filter.testament.contains(0)) { toggle(&filter.testament, 0) }
                                Chip(label: "New Testament", on: filter.testament.contains(1)) { toggle(&filter.testament, 1) }
                            }
                        }
                        if !top.isEmpty { group("Your topics") { ForEach(top, id: \.self) { k in topicChip(k) } } }
                        if !all.isEmpty { group("All tags") { ForEach(all, id: \.self) { k in topicChip(k) } } }
                        if !speakers.isEmpty {
                            group("Speakers") {
                                ForEach(speakers, id: \.self) { k in
                                    Chip(label: t.names[k], on: filter.speakers.contains(k)) { toggle(&filter.speakers, k) }
                                }
                            }
                        }
                        if !q.isEmpty && top.isEmpty && all.isEmpty && speakers.isEmpty {
                            Text("Nothing by that name").font(.app(size: 14)).foregroundStyle(c.subtext).padding(.top, 14)
                        }
                    }
                    .padding(.bottom, 8)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                HStack {
                    Spacer()
                    Button { close() } label: {
                        Text("Done").font(.app(size: 14, weight: .bold))
                            .foregroundStyle(app.theme.isLight ? Color.white : Color(red: 0.11, green: 0.114, blue: 0.141))
                            .padding(.horizontal, 16).padding(.vertical, 9)
                            .background(Capsule().fill(c.text))
                    }
                    .buttonStyle(BounceStyle())
                    .accessibilityIdentifier("FilterDone")
                }
                .padding(.top, 10)
            }
            .padding(.horizontal, 18).padding(.top, 16).padding(.bottom, 14)
            .frame(maxHeight: .infinity)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(c.sheet))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(c.stroke, lineWidth: 1))
            .padding(.horizontal, 12)
            .padding(.top, 60)
            .padding(.bottom, 8)
            .offset(y: shown ? 0 : 40)
            .scaleEffect(shown ? 1 : 0.94, anchor: .bottom)
            .opacity(shown ? 1 : 0)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("FilterSheet")
        }
        .onAppear { withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) { shown = true } }
    }

    private func topicChip(_ k: Int) -> some View {
        Chip(label: bible.tags.names[k], on: filter.topics.contains(k)) { toggle(&filter.topics, k) }
    }

    private func toggle<T: Hashable>(_ set: inout Set<T>, _ v: T) {
        if set.contains(v) { set.remove(v) } else { set.insert(v) }
    }

    private func group<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SettingLabel(text: title)
            FlowLayout { content() }
        }
        .padding(.top, 6)
    }

    private func close() {
        withAnimation(.easeIn(duration: 0.2)) { shown = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { app.filterOpen = false }
    }
}

/// The Search tab: the bar (the keyboard comes up as you arrive), with the books under it until you type.
struct SearchScreen: View {
    @EnvironmentObject var app: AppState
    let bible: Bible
    @FocusState private var focused: Bool

    var body: some View {
        let c = app.ui
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BrowseHeader(title: "Search", subtitle: nil, showBack: true)
                SearchBar(filter: app.searchFilter, query: $app.searchQuery, focused: $focused)
                    .padding(.top, 8)
                if app.searchQuery.trimmingCharacters(in: .whitespaces).isEmpty && app.searchFilter.count == 0 {
                    BookTiles(bible: bible)
                } else {
                    SearchResults(filter: app.searchFilter, bible: bible, query: app.searchQuery) { focused = false }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, BottomBar.contentInset + 16)
            .foregroundStyle(c.text)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .accessibilityIdentifier("SearchScreen")
        .onAppear {
            // The keyboard comes up once the screen has arrived (not while it's being swiped in).
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { if app.screen == .books && app.swipe == nil { focused = true } }
        }
    }
}

/// The search over Home: pull down from the top and everything behind blurs while the bar drops in.
struct SpotlightOverlay: View {
    @EnvironmentObject var app: AppState
    let bible: Bible
    @StateObject private var local = SpotQuery()
    @FocusState private var focused: Bool

    var body: some View {
        let p = app.spot, t = min(1, p)
        ZStack(alignment: .top) {
            Rectangle().fill(.ultraThinMaterial)
                .overlay(Color.black.opacity(app.theme.isLight ? 0 : 0.18))
                .ignoresSafeArea()
                .opacity(t)
                .onTapGesture { app.closeSpot() }
            if app.spotOpen {
                ScrollView {
                    SearchResults(filter: app.searchFilter, bible: bible, query: local.query) {
                        focused = false
                        app.closeSpot(animated: false)
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 40)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                .padding(.top, 70)
                .transition(.opacity.combined(with: .offset(y: -8)))
            }
            SearchBar(filter: app.searchFilter, query: $local.query, focused: $focused, onCancel: { app.closeSpot() })
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .opacity(min(1, p * 1.4))
                .offset(y: (t - 1) * 64 + max(0, p - 1) * 14)
        }
        .gesture(DragGesture(minimumDistance: 30).onEnded { v in
            if v.translation.height < -60 { app.closeSpot() } // a drag up puts it away
        })
        .onChange(of: app.spotOpen) { _, open in if open { focused = true } }
        .onAppear { if app.spotOpen { focused = true } }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("Spotlight")
    }
}

final class SpotQuery: ObservableObject {
    @Published var query = ""
}

/// Reads how far the scroll view it sits in is pulled down past its top, straight from UIKit (SwiftUI's
/// own geometry can't tell where the top rests), and when the finger lets go.
struct TopPullReader: UIViewRepresentable {
    let onPull: (CGFloat) -> Void
    let onRelease: (CGFloat) -> Void

    func makeUIView(context: Context) -> ReaderView { ReaderView() }

    func updateUIView(_ v: ReaderView, context: Context) {
        v.onPull = onPull
        v.onRelease = onRelease
        v.attach()
    }

    final class ReaderView: UIView {
        var onPull: (CGFloat) -> Void = { _ in }
        var onRelease: (CGFloat) -> Void = { _ in }
        private weak var scroll: UIScrollView?
        private var watch: NSKeyValueObservation?

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            backgroundColor = .clear
        }

        required init?(coder: NSCoder) { fatalError("not used") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            attach()
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            attach()
        }

        private func over(_ s: UIScrollView) -> CGFloat { max(0, -(s.contentOffset.y + s.adjustedContentInset.top)) }

        func attach() {
            guard scroll == nil, window != nil else { return }
            var v = superview
            while let s = v, !(s is UIScrollView) { v = s.superview }
            guard let s = v as? UIScrollView else { return }
            scroll = s
            watch = s.observe(\.contentOffset, options: [.new]) { [weak self] s, _ in
                guard let self else { return }
                DispatchQueue.main.async { self.onPull(self.over(s)) }
            }
            s.panGestureRecognizer.addTarget(self, action: #selector(panned(_:)))
        }

        @objc private func panned(_ g: UIPanGestureRecognizer) {
            guard let s = scroll, g.state == .ended || g.state == .cancelled else { return }
            onRelease(over(s))
        }
    }
}
