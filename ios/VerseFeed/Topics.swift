import SwiftUI
import UniformTypeIdentifiers
import UserNotifications

// MARK: - Topic views

/// How often you've seen each topic, day by day, for the recap's most viewed topics: a verse on screen
/// counts once for each of its topics. Stored as "day:tag.count,tag.count;…", as on Android and the web
/// (the topics are the same in both translations).
final class TopicViews {
    private static let key = "topic_views"
    private let defaults: UserDefaults
    private var days: [Int: [Int: Int]] = [:]
    private var dirty = false

    init(defaults: UserDefaults) {
        self.defaults = defaults
        for p in (defaults.string(forKey: TopicViews.key) ?? "").split(separator: ";") {
            let parts = p.split(separator: ":", maxSplits: 1)
            guard parts.count == 2, let day = Int(parts[0]) else { continue }
            var d: [Int: Int] = [:]
            for q in parts[1].split(separator: ",") {
                let tc = q.split(separator: ".")
                if tc.count == 2, let t = Int(tc[0]), let c = Int(tc[1]) { d[t] = c }
            }
            days[day] = d
        }
    }

    /// Verse i came on screen. Kept in memory until flush().
    func saw(_ b: Bible, _ i: Int) {
        let tags = b.tags, today = Tracker.today
        var d = days[today] ?? [:]
        for k in 0..<Tags.perVerse {
            let t = tags.get(i, k)
            if t < 0 { break }
            if t < tags.messages { d[t, default: 0] += 1 }
        }
        days[today] = d
        dirty = true
    }

    func flush() {
        guard dirty else { return }
        dirty = false
        let s = days.keys.sorted().map { day in
            "\(day):" + days[day]!.map { "\($0.key).\($0.value)" }.joined(separator: ",")
        }.joined(separator: ";")
        defaults.set(s, forKey: TopicViews.key)
    }

    /// The most first; ties in tag order.
    static func order(_ a: (tag: Int, count: Int), _ b: (tag: Int, count: Int)) -> Bool {
        if a.count != b.count { return a.count > b.count }
        return a.tag < b.tag
    }

    /// (tag, views) from that day on, the most first.
    func since(_ from: Int) -> [(tag: Int, count: Int)] {
        var c: [Int: Int] = [:]
        for (day, d) in days where day >= from { for (t, n) in d { c[t, default: 0] += n } }
        return c.map { (tag: $0.key, count: $0.value) }.sorted(by: TopicViews.order)
    }
}

// MARK: - The daily notification

/// The daily notification (off unless turned on in Settings): the verse of the day at the time Settings chose.
/// The next two weeks are set up whenever the app opens, each with its own day's verse.
final class Reminder: NSObject, UNUserNotificationCenterDelegate {
    static let key = "reminder"
    private static let days = 14
    weak var app: AppState?
    private var openDaily = false

    override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    var on: Bool { UserDefaults.standard.integer(forKey: Reminder.key) != 0 }

    /// When it comes, in minutes after midnight (8 in the morning unless Settings says otherwise).
    static var time: Int {
        get {
            let d = UserDefaults.standard
            return d.object(forKey: "reminder_time") == nil ? 8 * 60 : max(0, min(24 * 60 - 1, d.integer(forKey: "reminder_time")))
        }
        set { UserDefaults.standard.set(newValue, forKey: "reminder_time") }
    }

    /// Turned on or off in Settings. On asks to send notifications first; if that's declined it goes back off.
    func set(_ on: Bool, _ b: Bible, done: @escaping (Bool) -> Void) {
        guard on else {
            UserDefaults.standard.set(0, forKey: Reminder.key)
            schedule(b)
            done(false)
            return
        }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { ok, _ in
            DispatchQueue.main.async {
                UserDefaults.standard.set(ok ? 1 : 0, forKey: Reminder.key)
                self.schedule(b)
                done(ok)
            }
        }
    }

    /// The next two weeks' notifications, each with that day's verse (or none, if it's off).
    func schedule(_ b: Bible) {
        let center = UNUserNotificationCenter.current()
        let ids = (0..<Reminder.days).map { "daily-\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        guard on, !b.daily.isEmpty else { return }
        let cal = Calendar.current, now = Date()
        let t = Reminder.time
        for k in 0..<Reminder.days {
            guard let day = cal.date(byAdding: .day, value: k, to: now),
                  let at = cal.date(bySettingHour: t / 60, minute: t % 60, second: 0, of: day), at > now else { continue }
            let n = Int(floor(at.timeIntervalSince1970 / 86_400)) // as AppState.dailyIndex counts days
            let i = b.daily[((n % b.daily.count) + b.daily.count) % b.daily.count]
            let content = UNMutableNotificationContent()
            content.title = "Verse of the day \u{00B7} \(b.ref(i))"
            content.body = b.text[i]
            content.sound = .default
            let when = cal.dateComponents([.year, .month, .day, .hour, .minute], from: at)
            center.add(UNNotificationRequest(identifier: "daily-\(k)", content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }

    /// Tapped: today's verse.
    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler done: @escaping () -> Void) {
        DispatchQueue.main.async {
            if let app = self.app, app.bible != nil { app.openDailyFromNotification() } else { self.openDaily = true }
            done()
        }
    }

    /// The app was opened by a tap on the notification before the Bible had loaded.
    func takePending() -> Bool {
        defer { openDaily = false }
        return openDaily
    }
}

extension AppState {
    func openDailyFromNotification() {
        if settingsOpen { closeSettings() }
        if noteEditing != nil { closeNote(noteDraft) }
        if case .feed(.daily, _) = screen { return }
        openDaily()
    }

    // MARK: topics

    /// How often each topic (the tags that are messages, not speakers) comes up in the verses you've
    /// saved and written notes on, the most first. Only what you did from `from` (ms).
    func topicCounts(_ b: Bible, from: Int64 = 0) -> [(tag: Int, count: Int)] {
        let tags = b.tags
        var c: [Int: Int] = [:]
        let ids = likes.saved.filter { $0.value >= from }.map(\.key) + myNotes.all.filter { $0.at >= from }.map(\.id)
        for id in ids {
            guard let i = Likes.index(b, id) else { continue }
            for k in 0..<Tags.perVerse {
                let t = tags.get(i, k)
                if t < 0 { break }
                if t < tags.messages { c[t, default: 0] += 1 }
            }
        }
        return c.map { (tag: $0.key, count: $0.value) }.sorted(by: TopicViews.order)
    }

    /// The ten topics on the Topics page: yours first, then the Bible's most common ones.
    func topTopics(_ b: Bible) -> [(tag: Int, count: Int)] {
        var top = Array(topicCounts(b).prefix(10))
        if top.count < 10 {
            let have = Set(top.map(\.tag)), tags = b.tags
            let size: [Int] = tags.lists.map { $0.count }
            var common: [Int] = Array(0..<tags.messages).filter { !have.contains($0) }
            common.sort { (x: Int, y: Int) -> Bool in size[x] != size[y] ? size[x] > size[y] : x < y }
            for t in common.prefix(10 - top.count) { top.append((tag: t, count: 0)) }
        }
        return top
    }

    func topicsSubtitle(_ b: Bible) -> String {
        topTopics(b).prefix(3).map { b.tags.names[$0.tag] }.joined(separator: ", ") + " and more"
    }

    // MARK: your notes

    /// Your notes that match the search (in the note or its reference), the newest first.
    var matchingNotes: [MyNotes.Note] {
        let q = notesQuery.trimmingCharacters(in: .whitespacesAndNewlines).folded
        return myNotes.all.filter { q.isEmpty || $0.text.folded.contains(q) || Likes.ref($0.id).folded.contains(q) }
    }
}

extension String {
    /// Lower case, with curly quotes made straight (for search).
    var folded: String {
        lowercased().replacingOccurrences(of: "\u{2018}", with: "'").replacingOccurrences(of: "\u{2019}", with: "'")
            .replacingOccurrences(of: "\u{201C}", with: "\"").replacingOccurrences(of: "\u{201D}", with: "\"")
    }
}

extension MyNotes {
    static func countText(_ n: Int) -> String { n == 1 ? "1 note" : "\(n.formatted()) notes" }
}

// MARK: - Topics

struct TopicsScreen: View {
    @EnvironmentObject var app: AppState
    let bible: Bible
    @State private var shown = false

    var body: some View {
        let c = app.ui, tags = bible.tags, top = app.topTopics(bible)
        let yours = top.contains { $0.count > 0 }, most = max(1, top.map(\.count).max() ?? 1)
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                BrowseHeader(title: "Topics", subtitle: yours ? "Your top 10, from the verses you save and write about"
                             : "Save verses or write notes to make these yours", showBack: true)
                ForEach(Array(top.enumerated()), id: \.offset) { k, t in
                    let sub = Tracker.verses(tags.lists[t.tag].count) + (t.count > 0 ? " \u{00B7} \(t.count.formatted()) of yours" : "")
                    Button { app.openTopic(t.tag) } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(tags.names[t.tag]).font(.app(size: 16, weight: .bold)).foregroundStyle(c.text)
                                Spacer()
                                Text("\u{203A}").font(.app(size: 20)).foregroundStyle(c.subtext)
                            }
                            Text(sub).font(.app(size: 13)).foregroundStyle(c.subtext)
                            if t.count > 0 {
                                MeterBar(share: Double(t.count) / Double(most), height: 6, delay: 0.15 + Double(k) * 0.03)
                                    .padding(.top, 7)
                            }
                        }
                        .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 13)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(c.surface))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(c.stroke, lineWidth: 1))
                    }
                    .buttonStyle(BounceStyle())
                    .popIn(shown, delay: 0.07 + Double(k) * 0.03)
                    .accessibilityLabel("\(tags.names[t.tag]), \(sub)")
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, BottomBar.contentInset + 16)
        }
        .scrollIndicators(.hidden)
        .onAppear { shown = true }
    }
}

// MARK: - Your notes

struct NotesFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data

    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

/// Your notes, newest first, with search, export and import. A note opens its verse in a feed of them.
/// How a note's date is written ("Dec 9", "Dec 9, 2025"). Date formats load their language's data the
/// first time they're used, which takes a moment: warm() does that in the background as the app starts,
/// so it doesn't happen while Your notes slides in.
enum NoteDates {
    static let thisYear = formatter("MMMd")
    static let older = formatter("MMMdyyyy")

    private static func formatter(_ template: String) -> DateFormatter {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate(template)
        return f
    }

    static func warm() {
        DispatchQueue.global(qos: .utility).async {
            _ = thisYear.string(from: .now)
            _ = older.string(from: .now)
        }
    }
}

struct NotesScreen: View {
    @EnvironmentObject var app: AppState
    let bible: Bible
    @State private var notes: [MyNotes.Note] = []
    @State private var all = 0
    @State private var query = ""
    @State private var shown = false
    @State private var top: Int?
    @State private var exporting = false
    @State private var importing = false
    @State private var file = NotesFile(data: Data())
    @State private var live = false // the real search field is in (see search)
    @FocusState private var searching: Bool

    /// The notes are listed from the first frame, so the page isn't laid out twice as it slides in.
    init(app: AppState, bible: Bible) {
        self.bible = bible
        let list = app.matchingNotes
        _notes = State(initialValue: list)
        _all = State(initialValue: app.myNotes.count)
        _query = State(initialValue: app.notesQuery)
        app.notedOrder = list.compactMap { Likes.index(bible, $0.id) }
    }

    var body: some View {
        let c = app.ui
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 8) {
                BrowseHeader(title: "Your notes", subtitle: all == 0 ? "What you write about verses is kept here" : MyNotes.countText(all),
                             showBack: true)
                    .id(-2)
                HStack(spacing: 8) {
                    if all > 0 {
                        pill("Export") {
                            file = NotesFile(data: app.myNotes.export())
                            exporting = true
                        }
                    }
                    pill("Import") { importing = true }
                }
                .padding(.horizontal, 4)
                .popIn(shown, delay: 0.07)
                .id(-1)
                if all > 0 {
                    search(c)
                        .padding(.horizontal, 16).frame(height: 48)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(c.surface))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(c.stroke, lineWidth: 1))
                        .popIn(shown, delay: 0.09)
                        .onChange(of: query) { _, q in
                            app.notesQuery = q
                            reload()
                        }
                    if notes.isEmpty {
                        Text("No notes match").font(.app(size: 13)).foregroundStyle(c.subtext).padding(.horizontal, 4).padding(.top, 4)
                    }
                } else {
                    VStack(spacing: 4) {
                        Image(systemName: "pencil").font(.app(size: 44, weight: .semibold)).foregroundStyle(c.subtext)
                            .frame(width: 56, height: 56).padding(.bottom, 12)
                        Text("No notes yet").font(.app(size: 17, weight: .bold)).foregroundStyle(c.text)
                        Text("Tap the pencil beside a verse while you read, and what you write is kept here.")
                            .font(.app(size: 14)).foregroundStyle(c.subtext).multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 24).padding(.top, 72)
                    .popIn(shown, delay: 0.11)
                }
                ForEach(Array(notes.enumerated()), id: \.element.id) { i, n in
                    row(n)
                        .popIn(shown || i >= 12, delay: 0.11 + Double(min(i, 12)) * 0.024)
                        .id(n.id)
                }
            }
            .scrollTargetLayout()
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, BottomBar.contentInset + 16)
        }
        .scrollPosition(id: $top, anchor: .top)
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.immediately)
        .onAppear {
            // Listed in init; again only if something changed since (a note written on its verse).
            let now = app.matchingNotes
            if now.map(\.id) != notes.map(\.id) || now.map(\.at) != notes.map(\.at) { reload() }
            if let at = app.notesTop { // back from a verse: the same spot, already in place
                app.notesTop = nil
                shown = true
                DispatchQueue.main.async { top = at }
            } else {
                DispatchQueue.main.async { shown = true }
            }
        }
        .fileExporter(isPresented: $exporting, document: file, contentType: .json, defaultFilename: "verse-feed-notes-\(NotesScreen.day())") { r in
            switch r {
            case .success: app.say("Exported \(MyNotes.countText(app.myNotes.count))")
            case .failure: app.say("Couldn\u{2019}t save the file")
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json, .plainText, .data]) { r in
            if case .success(let url) = r { load(url) }
        }
    }

    /// The search field. The first text field an app shows loads the keyboard's machinery, which stalls a
    /// frame or two; so a look-alike stands in for it until it's tapped, when the keyboard comes up anyway.
    @ViewBuilder
    private func search(_ c: UIColors) -> some View {
        if live {
            TextField("Search your notes", text: $query)
                .font(.app(size: 16))
                .foregroundStyle(c.text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($searching)
                .accessibilityLabel("Search your notes")
        } else {
            Button {
                live = true
                DispatchQueue.main.async { searching = true }
            } label: {
                Text(query.isEmpty ? "Search your notes" : query)
                    .font(.app(size: 16))
                    .foregroundStyle(query.isEmpty ? Color(uiColor: .placeholderText) : c.text)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Search your notes")
        }
    }

    private func reload() {
        all = app.myNotes.count
        notes = app.matchingNotes
        app.notedOrder = notes.compactMap { Likes.index(bible, $0.id) }
    }

    private func load(_ url: URL) {
        DispatchQueue.global(qos: .userInitiated).async {
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
            var data = size <= Likes.maxFileBytes ? try? Data(contentsOf: url) : nil
            if let d = data, d.starts(with: [0xEF, 0xBB, 0xBF]) { data = d.dropFirst(3).withUnsafeBytes { Data($0) } }
            DispatchQueue.main.async {
                guard let d = data, let r = app.myNotes.importFile(d, bible, now: Likes.now) else {
                    app.say("That isn\u{2019}t a Verse Feed notes file")
                    return
                }
                if r.added == 0 {
                    app.say(r.kept == 0 ? "No notes in that file" : "You already have notes on \(Tracker.verses(r.kept))")
                } else {
                    app.say("Added \(MyNotes.countText(r.added))" + (r.kept > 0 ? ", \(r.kept) kept as they were" : ""))
                    withAnimation(.easeOut(duration: 0.25)) { reload() }
                }
            }
        }
    }

    private func row(_ n: MyNotes.Note) -> some View {
        let c = app.ui, index = Likes.index(bible, n.id)
        let flat = n.text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let d = Date(timeIntervalSince1970: Double(n.at) / 1000)
        let sameYear = Calendar.current.isDate(d, equalTo: .now, toGranularity: .year)
        let when = (sameYear ? NoteDates.thisYear : NoteDates.older).string(from: d)
        return Button {
            guard let index, let at = app.notedOrder.firstIndex(of: index) else { return }
            app.notesTop = top ?? -2
            app.go(.feed(.noted, at), from: .trailing)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(Likes.ref(n.id)).font(.app(size: 16, weight: .bold)).foregroundStyle(c.text)
                    Spacer()
                    Text(when).font(.app(size: 12)).foregroundStyle(c.subtext)
                }
                Text(marked(flat)).font(.app(size: 14)).foregroundStyle(c.text)
                    .lineLimit(3).multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(c.surface))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(c.stroke, lineWidth: 1))
            .opacity(index == nil ? 0.6 : 1) // a verse this translation doesn't have
        }
        .buttonStyle(BounceStyle())
        .accessibilityLabel("\(Likes.ref(n.id)): \(flat)")
    }

    /// The note with the search's matches in bold.
    private func marked(_ s: String) -> AttributedString {
        var a = AttributedString(s)
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).folded
        guard !q.isEmpty else { return a }
        let f = s.folded
        guard f.count == s.count else { return a }
        var from = f.startIndex
        while let r = f.range(of: q, range: from..<f.endIndex) {
            let lo = f.distance(from: f.startIndex, to: r.lowerBound), len = f.distance(from: r.lowerBound, to: r.upperBound)
            let start = a.index(a.startIndex, offsetByCharacters: lo), end = a.index(start, offsetByCharacters: len)
            a[start..<end].font = .app(size: 14, weight: .bold)
            from = r.upperBound
        }
        return a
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

    private static func day() -> String {
        let d = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: .now)
        return String(format: "%04d-%02d-%02d", d.year ?? 0, d.month ?? 0, d.day ?? 0)
    }
}
