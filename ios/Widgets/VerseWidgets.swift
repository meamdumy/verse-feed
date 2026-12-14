import WidgetKit
import SwiftUI
import AppIntents

// The two home screen widgets. Each shows one verse with an up and a down arrow on its right: the verse
// of the day, whose arrows walk through the verses around it (its context), and Shuffle, whose arrows
// step back through the verses it showed and on to new random ones. Tapping the verse opens it in the app.

@main
struct VerseWidgets: WidgetBundle {
    var body: some Widget {
        DailyWidget()
        ShuffleWidget()
    }
}

// MARK: - The text

/// One translation's verses, read from the app's own copy (or the widget's, if the app's can't be read).
final class WidgetText {
    let keys: [String] // "JHN 3:16"
    let refs: [String] // "John 3:16"
    let texts: [String]
    let daily: [Int]

    private static var cache: [String: WidgetText] = [:]
    private static let names = [
        "Genesis", "Exodus", "Leviticus", "Numbers", "Deuteronomy", "Joshua", "Judges", "Ruth",
        "1 Samuel", "2 Samuel", "1 Kings", "2 Kings", "1 Chronicles", "2 Chronicles", "Ezra",
        "Nehemiah", "Esther", "Job", "Psalm", "Proverbs", "Ecclesiastes", "Song of Solomon",
        "Isaiah", "Jeremiah", "Lamentations", "Ezekiel", "Daniel", "Hosea", "Joel", "Amos",
        "Obadiah", "Jonah", "Micah", "Nahum", "Habakkuk", "Zephaniah", "Haggai", "Zechariah",
        "Malachi", "Matthew", "Mark", "Luke", "John", "Acts", "Romans", "1 Corinthians", "2 Corinthians",
        "Galatians", "Ephesians", "Philippians", "Colossians", "1 Thessalonians",
        "2 Thessalonians", "1 Timothy", "2 Timothy", "Titus", "Philemon", "Hebrews", "James",
        "1 Peter", "2 Peter", "1 John", "2 John", "3 John", "Jude", "Revelation",
    ]

    private static func url(_ name: String) -> URL? {
        // The widget lives inside the app (VerseFeed.app/PlugIns/…appex): the app's texts are two folders up.
        let app = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
        let there = app.appendingPathComponent(name + ".txt")
        if FileManager.default.isReadableFile(atPath: there.path) { return there }
        return Bundle.main.url(forResource: name, withExtension: "txt")
    }

    static func load(_ file: String) -> WidgetText {
        if let t = cache[file] { return t }
        var keys: [String] = [], refs: [String] = [], texts: [String] = []
        var books: [String: Int] = [:]
        let content = url(file).flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
        for raw in content.split(whereSeparator: { $0 == "\n" || $0 == "\r\n" || $0 == "\r" }) {
            var line = Substring(raw)
            if line.first == "\u{FEFF}" { line = line.dropFirst() }
            guard let a = line.firstIndex(of: " ") else { continue }
            let rest = line[line.index(after: a)...]
            guard let b = rest.firstIndex(of: " ") else { continue }
            let code = String(line[..<a]), cv = String(rest[..<b])
            let body = rest[rest.index(after: b)...].trimmingCharacters(in: .whitespaces)
            guard cv.contains(":"), !body.isEmpty else { continue }
            let bk = books[code] ?? books.count
            books[code] = bk
            keys.append(code + " " + cv)
            refs.append((bk < names.count ? names[bk] : code) + " " + cv)
            texts.append(body)
        }
        var at: [String: Int] = [:]
        for (i, k) in keys.enumerated() { at[k] = i }
        let dailyText = url("daily").flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
        var daily = dailyText.split(separator: "\n").compactMap { at[$0.trimmingCharacters(in: .whitespacesAndNewlines)] }
        if daily.isEmpty { daily = [0] }
        if keys.isEmpty { keys = ["JHN 3:16"]; refs = ["John 3:16"]; texts = ["Open Verse Feed to read today\u{2019}s verse."] }
        let t = WidgetText(keys: keys, refs: refs, texts: texts, daily: daily)
        cache[file] = t
        return t
    }

    private init(keys: [String], refs: [String], texts: [String], daily: [Int]) {
        self.keys = keys
        self.refs = refs
        self.texts = texts
        self.daily = daily
    }

    var count: Int { texts.count }

    /// Today's verse (the same rotation as the app's: days since 1970, in UTC days).
    var dailyIndex: Int {
        let n = Int(floor(Date().timeIntervalSince1970 / 86_400))
        return daily[((n % daily.count) + daily.count) % daily.count]
    }
}

// MARK: - Settings (which translation)

enum WidgetTranslation: String, AppEnum {
    case web, bsb

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Translation"
    static var caseDisplayRepresentations: [WidgetTranslation: DisplayRepresentation] = [
        .web: "World English Bible", .bsb: "Berean Standard Bible",
    ]
}

struct TranslationIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Verse Feed"
    static var description = IntentDescription("Pick the translation the widget shows.")

    @Parameter(title: "Translation", default: .web)
    var translation: WidgetTranslation
}

// MARK: - The arrows

/// What the arrows have done so far, kept in the widget's own settings.
enum WidgetState {
    static let d = UserDefaults.standard
    static func today() -> Int { Int(floor(Date().timeIntervalSince1970 / 86_400)) }

    /// How far the verse-of-the-day widget has walked from today's verse (it starts over each day).
    static var offset: Int {
        get { d.integer(forKey: "day") == today() ? d.integer(forKey: "offset") : 0 }
        set {
            d.set(newValue, forKey: "offset")
            d.set(today(), forKey: "day")
        }
    }

    /// Shuffle's verses so far and the one on show.
    static var history: [Int] {
        get { d.array(forKey: "history") as? [Int] ?? [] }
        set { d.set(Array(newValue.suffix(50)), forKey: "history") }
    }

    static var position: Int {
        get { d.object(forKey: "position") == nil ? -1 : d.integer(forKey: "position") }
        set { d.set(newValue, forKey: "position") }
    }
}

struct DailyStep: AppIntent {
    static var title: LocalizedStringResource = "Another verse in context"
    static var isDiscoverable = false

    @Parameter(title: "Direction") var direction: Int

    init() {}
    init(_ dir: Int) { direction = dir }

    func perform() async throws -> some IntentResult {
        let t = WidgetText.load("web")
        let base = t.dailyIndex
        WidgetState.offset = max(-base, min(t.count - 1 - base, WidgetState.offset + direction))
        return .result()
    }
}

struct ShuffleStep: AppIntent {
    static var title: LocalizedStringResource = "Another random verse"
    static var isDiscoverable = false

    @Parameter(title: "Direction") var direction: Int

    init() {}
    init(_ dir: Int) { direction = dir }

    func perform() async throws -> some IntentResult {
        ShuffleStep.step(direction)
        return .result()
    }

    static func step(_ dir: Int) {
        var h = WidgetState.history
        var pos = WidgetState.position
        if pos < 0 || pos >= h.count { pos = h.count - 1 }
        if dir < 0 {
            pos = max(0, pos - 1)
        } else if pos + 1 < h.count {
            pos += 1
        } else {
            h.append(Int.random(in: 0..<WidgetText.load("web").count))
            if h.count > 50 { h = Array(h.suffix(50)) }
            pos = h.count - 1
        }
        WidgetState.history = h
        WidgetState.position = pos
    }
}

// MARK: - The widgets

struct VerseEntry: TimelineEntry {
    let date: Date
    let heading: String
    let ref: String
    let key: String
    let text: String
    let colors: [Color]
    let canGoBack: Bool
    let shuffle: Bool
}

private let accent = [Color(red: 0x37 / 255, green: 0x30 / 255, blue: 0xA3 / 255), Color(red: 0x7C / 255, green: 0x3A / 255, blue: 0xED / 255)]
private let palettes: [(UInt32, UInt32)] = [
    (0x1E1B4B, 0x4338CA), (0x0F172A, 0x0E7490), (0x052E16, 0x15803D), (0x3B0764, 0x9333EA),
    (0x431407, 0xB8400B), (0x172554, 0x2563EB), (0x4C0519, 0xBE123C), (0x1C1917, 0x57534E),
    (0x042F2E, 0x0F766E), (0x3A1D04, 0x95590A),
]
private func color(_ v: UInt32) -> Color {
    Color(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
}

private func midnight() -> Date {
    // The next UTC day, when the verse of the day changes.
    Date(timeIntervalSince1970: Double(WidgetState.today() + 1) * 86_400 + 1)
}

struct DailyProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> VerseEntry {
        VerseEntry(date: .now, heading: "VERSE OF THE DAY", ref: "John 3:16", key: "JHN 3:16",
                   text: "For God so loved the world, that he gave his only born Son, that whoever believes in him should not perish, but have eternal life.",
                   colors: accent, canGoBack: true, shuffle: false)
    }

    func entry(_ c: TranslationIntent) -> VerseEntry {
        let t = WidgetText.load(c.translation.rawValue)
        let base = t.dailyIndex, o = WidgetState.offset
        let i = max(0, min(t.count - 1, base + o))
        let n = abs(o)
        let heading = o == 0 ? "VERSE OF THE DAY" : "IN CONTEXT \u{00B7} \(n) \(n == 1 ? "VERSE" : "VERSES") \(o > 0 ? "AFTER" : "BEFORE")"
        return VerseEntry(date: .now, heading: heading, ref: t.refs[i], key: t.keys[i], text: t.texts[i],
                          colors: accent, canGoBack: i > 0, shuffle: false)
    }

    func snapshot(for c: TranslationIntent, in context: Context) async -> VerseEntry { entry(c) }

    func timeline(for c: TranslationIntent, in context: Context) async -> Timeline<VerseEntry> {
        Timeline(entries: [entry(c)], policy: .after(midnight()))
    }
}

struct ShuffleProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> VerseEntry {
        VerseEntry(date: .now, heading: "SHUFFLE", ref: "Psalm 23:1", key: "PSA 23:1", text: "Yahweh is my shepherd: I shall lack nothing.",
                   colors: [color(0x0F172A), color(0x0E7490)], canGoBack: false, shuffle: true)
    }

    func entry(_ c: TranslationIntent) -> VerseEntry {
        if WidgetState.history.isEmpty { ShuffleStep.step(1) }
        let t = WidgetText.load(c.translation.rawValue), h = WidgetState.history
        var pos = WidgetState.position
        if pos < 0 || pos >= h.count { pos = h.count - 1 }
        let i = max(0, min(t.count - 1, h[pos]))
        let p = palettes[i % palettes.count] // like Colorful: each verse its own colours
        return VerseEntry(date: .now, heading: "SHUFFLE", ref: t.refs[i], key: t.keys[i], text: t.texts[i],
                          colors: [color(p.0), color(p.1)], canGoBack: pos > 0, shuffle: true)
    }

    func snapshot(for c: TranslationIntent, in context: Context) async -> VerseEntry { entry(c) }

    func timeline(for c: TranslationIntent, in context: Context) async -> Timeline<VerseEntry> {
        Timeline(entries: [entry(c)], policy: .never)
    }
}

struct VerseWidgetView: View {
    let entry: VerseEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.heading)
                    .font(.system(size: 11, weight: .bold)).tracking(1.2)
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1)
                Text(entry.text)
                    .font(.system(size: family == .systemLarge ? 22 : 17, design: .serif))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.55)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                Text(entry.ref)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            // The arrows, one above the other: up goes back, down goes on.
            VStack(spacing: 0) {
                arrow("chevron.up", back: true)
                    .opacity(entry.canGoBack ? 1 : 0.35)
                    .disabled(!entry.canGoBack)
                Spacer(minLength: 8)
                arrow("chevron.down", back: false)
            }
        }
        .padding(.leading, 18).padding(.trailing, 10).padding(.vertical, 12)
        .widgetURL(URL(string: "versefeed://verse/" + (entry.key.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? "")))
        .containerBackground(for: .widget) {
            LinearGradient(colors: entry.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
        }
    }

    @ViewBuilder private func arrow(_ symbol: String, back: Bool) -> some View {
        let dir = back ? -1 : 1
        Group {
            if entry.shuffle {
                Button(intent: ShuffleStep(dir)) { icon(symbol) }
            } else {
                Button(intent: DailyStep(dir)) { icon(symbol) }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(back ? "Previous verse" : "Next verse")
    }

    private func icon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 34, height: 34)
            .background(Circle().fill(Color.white.opacity(0.2)))
    }
}

struct DailyWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "daily", intent: TranslationIntent.self, provider: DailyProvider()) { e in
            VerseWidgetView(entry: e)
        }
        .configurationDisplayName("Verse of the day")
        .description("Today\u{2019}s verse; the arrows read the verses around it.")
        .supportedFamilies([.systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

struct ShuffleWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "shuffle", intent: TranslationIntent.self, provider: ShuffleProvider()) { e in
            VerseWidgetView(entry: e)
        }
        .configurationDisplayName("Shuffle")
        .description("A random verse; the arrows go back or on to another.")
        .supportedFamilies([.systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}
