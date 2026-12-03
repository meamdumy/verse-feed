import SwiftUI

/// The notes behind each verse's info button (notes.txt, made by notes/make-notes.mjs): the Tyndale
/// Open Study Notes, and each translation's own footnotes. Loaded the first time a verse's notes are
/// opened; `load` reads the file, so call it off the main thread.
///
/// One note per line: source (T, W or B), tab, reference ("JOH 3:16" or a passage, "JOH 11:1-57"),
/// tab, text with <p>, <b>, <i> and <a JOH 3:16> links.
final class Notes {
    /// A translation's footnotes on a verse, and Tyndale's notes on it.
    struct Result {
        let foot: [String]
        let study: [String]
    }

    private struct Passage {
        let from: Int, to: Int
        let text: String
    }

    /// The Tyndale notes' license asks for credit; it closes their part (the source is named above them).
    static let credit = "Adapted from Tyndale Open Study Notes, © 2022 Tyndale House Publishers, CC BY-SA 4.0."

    private static var shared: Notes?
    private static let lock = NSLock()

    static func load(codes: [String: Int]) -> Notes {
        lock.lock()
        defer { lock.unlock() }
        if let n = shared { return n }
        let n = Notes(codes: codes)
        shared = n
        return n
    }

    private var study: [[Int: [String]]]
    private var passages: [[Passage]]
    private var foot: [[[Int: [String]]]] // [translation][book]

    private static func at(_ c: Int, _ v: Int) -> Int { c * 1000 + v }

    private init(codes: [String: Int]) {
        let books = Bible.names.count
        study = Array(repeating: [:], count: books)
        passages = Array(repeating: [], count: books)
        foot = Array(repeating: Array(repeating: [:], count: books), count: 2)
        let url = Bundle.main.url(forResource: "notes", withExtension: "txt")
        let content = url.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
        for raw in content.split(whereSeparator: { $0 == "\n" || $0 == "\r\n" }) {
            if raw.first == "#" { continue }
            let f = raw.split(separator: "\t", maxSplits: 2, omittingEmptySubsequences: false)
            guard f.count == 3, f[0].count == 1, !f[2].isEmpty else { continue }
            let src = f[0], ref = f[1], text = String(f[2])
            let sp = ref.split(separator: " ")
            guard sp.count == 2, let b = codes[String(sp[0])] else { continue }
            let range = sp[1].split(separator: "-")
            let cv = range[0].split(separator: ":")
            guard cv.count == 2, let c = Int(cv[0]), let v = Int(cv[1]) else { continue }
            if src == "W" || src == "B" {
                foot[src == "W" ? 0 : 1][b][Notes.at(c, v), default: []].append(text)
            } else if src == "T" && range.count == 1 {
                study[b][Notes.at(c, v), default: []].append(text)
            } else if src == "T" && range.count == 2 {
                let end = range[1].split(separator: ":")
                let c2 = end.count == 2 ? Int(end[0]) ?? c : c
                guard let v2 = Int(end.last ?? "") else { continue }
                let label = "\(c):\(v)–" + (end.count == 2 ? "\(c2):" : "") + "\(v2)"
                passages[b].append(Passage(from: Notes.at(c, v), to: Notes.at(c2, v2), text: "<b>\(label)</b> " + text))
            }
        }
    }

    /// The notes on verse i. A verse without a note of its own gets the note on the shortest
    /// passage it's in, headed by that passage.
    func of(_ bible: Bible, _ i: Int) -> Result {
        let b = bible.book[i], k = Notes.at(bible.chapter[i], bible.verse[i])
        var s = study[b][k] ?? []
        if s.isEmpty {
            let best = passages[b].filter { $0.from <= k && k <= $0.to }.min { $0.to - $0.from < $1.to - $1.from }
            if let best { s = [best.text] }
        }
        return Result(foot: foot[bible.translation.rawValue][b][k] ?? [], study: s)
    }

    /// A note's paragraphs, with bold, italic and links ("versefeed://verse?JOH%203:16").
    static func paragraphs(_ s: String) -> [AttributedString] {
        s.components(separatedBy: "<p>").map { para in
            var out = AttributedString()
            var bold = 0, italic = 0
            var link: String?
            var rest = Substring(para)
            while !rest.isEmpty {
                guard let lt = rest.firstIndex(of: "<") else { out += piece(rest, bold, italic, link); break }
                if lt > rest.startIndex { out += piece(rest[..<lt], bold, italic, link) }
                guard let gt = rest[lt...].firstIndex(of: ">") else { out += piece(rest[lt...], bold, italic, link); break }
                let tag = rest[rest.index(after: lt)..<gt]
                switch tag {
                case "b": bold += 1
                case "/b": bold = max(0, bold - 1)
                case "i": italic += 1
                case "/i": italic = max(0, italic - 1)
                case "/a": link = nil
                default: if tag.hasPrefix("a ") { link = String(tag.dropFirst(2)) }
                }
                rest = rest[rest.index(after: gt)...]
            }
            return out
        }
    }

    private static func piece(_ s: Substring, _ bold: Int, _ italic: Int, _ link: String?) -> AttributedString {
        var a = AttributedString(String(s))
        var font = Font.system(size: 15, weight: bold > 0 ? .bold : .regular)
        if italic > 0 { font = font.italic() }
        a.font = font
        if let link, let q = link.addingPercentEncoding(withAllowedCharacters: .alphanumerics),
           let url = URL(string: "versefeed://verse?" + q) {
            a.link = url
            a.underlineStyle = .single
        }
        return a
    }

    /// "JOH 3:16" from a link, as a verse of this Bible (or the next one that exists).
    static func verse(_ url: URL, in bible: Bible) -> Int? {
        guard url.scheme == "versefeed", let q = url.query?.removingPercentEncoding else { return nil }
        let sp = q.split(separator: " ")
        guard sp.count == 2, let b = bible.codes[String(sp[0])] else { return nil }
        let cv = sp[1].split(separator: ":")
        guard cv.count == 2, let c = Int(cv[0]), let v = Int(cv[1]) else { return nil }
        return bible.indexOf(b, c, v) ?? bible.indexAtOrAfter(b, c, v)
    }
}

/// The notes on a verse, inside its box below a line: past six lines they scroll like a page,
/// fading out at the bottom while there is more.
struct NotesPanel: View {
    let result: Notes.Result
    let abbr: String
    let ref: String
    let colors: FeedColors
    let maxHeight: CGFloat
    /// Turns false to fold the notes away (the page removes them once they're folded).
    let open: Bool
    /// Where the notes are on screen and whether they scroll, so the feed leaves those swipes to them.
    let onFrame: (CGRect, Bool) -> Void
    let onLink: (URL) -> Void

    static let line: CGFloat = 21, lines: CGFloat = 6

    @State private var grown = false // unfolded: grows from nothing once the notes are measured
    @State private var lineShown = false
    @State private var wordsShown = false
    @State private var contentHeight: CGFloat = 0
    @State private var offset: CGFloat = 0

    var body: some View {
        let height = min(contentHeight, maxHeight)
        let scrolls = contentHeight > maxHeight + 1
        let more = scrolls && offset + height < contentHeight - 1
        VStack(alignment: .leading, spacing: 0) {
            Rectangle()
                .fill(colors.boxStroke)
                .frame(height: 1)
                .scaleEffect(x: lineShown ? 1 : 0.001, y: 1)
                .opacity(lineShown ? 1 : 0)
                .padding(.vertical, 15)
            ScrollView(.vertical, showsIndicators: false) {
                content
                    .background(GeometryReader { g in
                        Color.clear
                            .onAppear {
                                contentHeight = g.size.height
                                let quick = UIAccessibility.isReduceMotionEnabled
                                withAnimation(quick ? nil : .timingCurve(0.3, 0, 0.1, 1, duration: 0.42)) { grown = true }
                            }
                            .onChange(of: g.size.height) { _, h in contentHeight = h }
                            .onChange(of: g.frame(in: .named("notes")).minY) { _, y in offset = -y }
                    })
            }
            .coordinateSpace(name: "notes")
            .scrollBounceBehavior(.basedOnSize)
            .frame(height: height)
            .mask(LinearGradient(stops: [.init(color: .black, location: 0),
                                         .init(color: .black, location: more ? max(0, 1 - 36 / max(height, 1)) : 1),
                                         .init(color: more ? .clear : .black, location: 1)],
                                 startPoint: .top, endPoint: .bottom))
            .background(GeometryReader { g in
                Color.clear
                    .onAppear { onFrame(g.frame(in: .global), scrolls) }
                    .onChange(of: g.frame(in: .global)) { _, f in onFrame(f, scrolls) }
                    .onChange(of: scrolls) { _, s in onFrame(g.frame(in: .global), s) }
            })
            .opacity(wordsShown && open ? 1 : 0)
            .offset(y: wordsShown ? 0 : 10)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Notes on \(ref)")
            .accessibilityIdentifier("notes")
        }
        // The box grows as the notes unfold, and shrinks as they fold away.
        .frame(height: grown && open ? 31 + height : 0, alignment: .top)
        .clipped()
        .tint(colors.text)
        .environment(\.openURL, OpenURLAction { url in onLink(url); return .handled })
        .onAppear {
            let quick = UIAccessibility.isReduceMotionEnabled
            withAnimation(quick ? nil : .easeOut(duration: 0.26).delay(0.03)) { lineShown = true }
            withAnimation(quick ? nil : .easeOut(duration: 0.32).delay(0.1)) { wordsShown = true }
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !result.foot.isEmpty {
                label("\(abbr) footnotes")
                notes(result.foot)
            }
            if !result.study.isEmpty {
                label("Tyndale Open Study Notes").padding(.top, result.foot.isEmpty ? 0 : 16)
                notes(result.study)
                Text(Notes.credit)
                    .font(.system(size: 12))
                    .foregroundStyle(colors.sub)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 12)
            }
            if result.foot.isEmpty && result.study.isEmpty {
                Text("No notes on this verse").font(.system(size: 15)).foregroundStyle(colors.sub)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The source, in the same letters as the verse's reference.
    private func label(_ s: String) -> some View {
        Text(s.uppercased())
            .font(.system(size: 12, weight: .bold))
            .tracking(1.4)
            .foregroundStyle(colors.sub)
            .padding(.bottom, 8)
    }

    private func notes(_ list: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(list.enumerated()), id: \.offset) { _, s in
                ForEach(Array(Notes.paragraphs(s).enumerated()), id: \.offset) { _, p in
                    Text(p)
                        .foregroundStyle(colors.text)
                        .lineSpacing(NotesPanel.line - 18)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
