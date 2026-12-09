import Foundation

/// The streak (the days the app was opened) and the verses you've read.
///
/// Days are counted on the phone's own calendar, as days since 1 January 1970. Verses are kept by
/// book, chapter and verse number, so both translations share them: each chapter is a row of hex
/// digits, digit k holding verses 4k+1 to 4k+4 with the lowest bit first. Same as Android and the web.
final class Tracker: ObservableObject {
    @Published private(set) var changes = 0

    private let defaults: UserDefaults
    private var days = Set<Int>()
    private var chapters: [Int: [UInt8]] = [:] // book * 256 + chapter -> digits
    private weak var totalOf: Bible?
    private var total = 0
    /// What you did each day: verses read for the first time, seconds in the app, and verses read in
    /// all by the end of it (-1: none read that day).
    private var log: [Int: (verses: Int, seconds: Int, all: Int)] = [:]
    private var since: Date? // when the app came on screen; forgotten once it's added to the day's time

    init(defaults: UserDefaults) {
        self.defaults = defaults
        for p in (defaults.string(forKey: "days_opened") ?? "").split(separator: ",") {
            if let d = Int(p) { days.insert(d) }
        }
        for part in (defaults.string(forKey: "day_stats") ?? "").split(separator: ";") {
            let x = part.split(separator: ":").compactMap { Int($0) }
            guard x.count == 3 || x.count == 4, x.count == part.split(separator: ":").count else { continue }
            log[x[0]] = (x[1], x[2], x.count == 4 ? x[3] : -1)
        }
        for part in (defaults.string(forKey: "read_verses") ?? "").split(separator: ";") {
            let kv = part.split(separator: "=")
            guard kv.count == 2 else { continue }
            let bc = kv[0].split(separator: ".")
            guard bc.count == 2, let b = Int(bc[0]), let c = Int(bc[1]) else { continue }
            let digits = kv[1].compactMap { $0.hexDigitValue }.map { UInt8($0) }
            guard digits.count == kv[1].count, !digits.isEmpty else { continue }
            chapters[b * 256 + c] = digits
        }
    }

    // MARK: days

    private static let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    /// A day of the phone's own calendar, as a whole number.
    static func day(_ date: Date) -> Int {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        let midnight = utc.date(from: parts) ?? date
        return Int((midnight.timeIntervalSince1970 / 86_400).rounded())
    }

    static var today: Int { day(Date()) }

    /// Year, month (1-12) and day of a day number.
    static func parts(_ day: Int) -> (year: Int, month: Int, day: Int) {
        let c = utc.dateComponents([.year, .month, .day], from: Date(timeIntervalSince1970: Double(day) * 86_400))
        return (c.year ?? 1970, c.month ?? 1, c.day ?? 1)
    }

    /// The day number of a date given by its parts.
    static func number(_ year: Int, _ month: Int, _ day: Int) -> Int {
        let d = utc.date(from: DateComponents(year: year, month: month, day: day)) ?? Date()
        return Int((d.timeIntervalSince1970 / 86_400).rounded())
    }

    /// Counts today. Called on launch and whenever the app comes back.
    func markToday() {
        guard days.insert(Tracker.today).inserted else { return }
        defaults.set(days.sorted().map(String.init).joined(separator: ","), forKey: "days_opened")
        changes += 1
    }

    func opened(_ day: Int) -> Bool { days.contains(day) }
    var daysOpened: Int { days.count }
    var firstDay: Int { days.min() ?? Tracker.today }

    /// The first day the day log counted anything (today if nothing yet).
    var firstLogDay: Int { log.keys.min() ?? Tracker.today }

    /// Midnight at the start of a day number, on the phone's own calendar.
    static func date(_ day: Int) -> Date {
        let p = parts(day)
        return Calendar.current.date(from: DateComponents(year: p.year, month: p.month, day: p.day)) ?? Date()
    }

    /// Days in a row up to today (or up to yesterday, until today is counted).
    var streak: Int {
        var d = Tracker.today, n = 0
        if !days.contains(d) { d -= 1 }
        while days.contains(d - n) { n += 1 }
        return n
    }

    var longest: Int {
        var best = 0
        for d in days where !days.contains(d - 1) {
            var n = 1
            while days.contains(d + n) { n += 1 }
            best = max(best, n)
        }
        return best
    }

    // MARK: reading

    private func has(_ b: Int, _ c: Int, _ v: Int) -> Bool {
        guard let d = chapters[b * 256 + c] else { return false }
        let k = (v - 1) >> 2
        return k < d.count && (d[k] >> UInt8((v - 1) & 3)) & 1 == 1
    }

    func has(_ bible: Bible, _ i: Int) -> Bool { has(bible.book[i], bible.chapter[i], bible.verse[i]) }

    /// Counts verse i as read.
    func mark(_ bible: Bible, _ i: Int) {
        guard i >= 0, i < bible.count else { return }
        let b = bible.book[i], c = bible.chapter[i], v = bible.verse[i]
        guard !has(b, c, v) else { return }
        let key = b * 256 + c, k = (v - 1) >> 2
        var d = chapters[key] ?? []
        while d.count <= k { d.append(0) }
        d[k] |= UInt8(1 << ((v - 1) & 3))
        chapters[key] = d
        if totalOf === bible { total += 1 }
        store()
        var o = log[Tracker.today] ?? (0, 0, -1)
        o.verses += 1
        o.all = self.total(bible)
        log[Tracker.today] = o
        storeLog()
        changes += 1
    }

    private func store() {
        let parts: [String] = chapters.keys.sorted().compactMap { key in
            var d = chapters[key] ?? []
            while d.last == 0 { d.removeLast() }
            guard !d.isEmpty else { return nil }
            return "\(key >> 8).\(key & 255)=" + d.map { String($0, radix: 16) }.joined()
        }
        defaults.set(parts.joined(separator: ";"), forKey: "read_verses")
    }

    /// How many verses of this translation you've read.
    func total(_ bible: Bible) -> Int {
        if totalOf !== bible {
            totalOf = bible
            total = (0..<bible.count).reduce(0) { $0 + (has(bible, $1) ? 1 : 0) }
        }
        return total
    }

    /// (read, verses) for each book.
    func books(_ bible: Bible) -> [(read: Int, all: Int)] {
        var out = Array(repeating: (read: 0, all: 0), count: Bible.names.count)
        for i in 0..<bible.count {
            out[bible.book[i]].all += 1
            if has(bible, i) { out[bible.book[i]].read += 1 }
        }
        return out
    }

    func clearReading() {
        chapters = [:]
        total = 0
        defaults.removeObject(forKey: "read_verses")
        var o = log[Tracker.today] ?? (0, 0, -1)
        o.all = 0 // from today it counts from nothing
        log[Tracker.today] = o
        storeLog()
        changes += 1
    }

    // MARK: each day

    private func storeLog() {
        defaults.set(log.keys.sorted().map { d in
            let o = log[d]!
            return "\(d):\(o.verses):\(o.seconds):\(o.all)"
        }.joined(separator: ";"), forKey: "day_stats")
    }

    /// Verses read that day, seconds in the app, and verses read in all by the end of it.
    func dayStats(_ day: Int) -> (verses: Int, seconds: Int, all: Int) {
        let o = log[day] ?? (0, 0, -1)
        var all = o.all
        if all < 0 { // nothing read that day: as it was after the last day something was
            all = log.filter { $0.key < day && $0.value.all >= 0 }.max { $0.key < $1.key }?.value.all ?? 0
        }
        return (o.verses, o.seconds, all)
    }

    /// The app came on screen.
    func enter() {
        if since == nil { since = Date() }
    }

    /// The app left the screen: the time since it came on is added to each day it covers (split at
    /// midnight), and when it came on is forgotten.
    func exit() {
        guard let start = since else { return }
        since = nil
        let end = Date()
        var a = start
        while a < end {
            let next = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: a)) ?? end
            let b = min(end, next)
            let d = Tracker.day(a)
            var o = log[d] ?? (0, 0, -1)
            o.seconds += Int((b.timeIntervalSince(a)).rounded())
            log[d] = o
            a = b
        }
        storeLog()
        changes += 1
    }

    /// Counts the time so far (to show it) and carries on.
    func flush() {
        guard since != nil else { return }
        exit()
        since = Date()
    }

    /// "Tuesday, December 1".
    static func label(_ day: Int) -> String {
        let p = parts(day)
        let date = DateComponents(calendar: .current, year: p.year, month: p.month, day: p.day).date ?? Date()
        return date.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }

    /// How long, in words: "Under 1 min", "18 min", "1 hr 5 min".
    static func duration(_ seconds: Int) -> String {
        let min = seconds / 60
        if min < 1 { return "Under 1 min" }
        if min < 60 { return "\(min) min" }
        return "\(min / 60) hr" + (min % 60 > 0 ? " \(min % 60) min" : "")
    }

    /// A share as a percentage: tenths below 10%, and never rounded up to 100.
    static func percent(_ part: Int, _ whole: Int) -> String {
        guard part > 0, whole > 0 else { return "0%" }
        if part >= whole { return "100%" }
        let p = 100 * Double(part) / Double(whole)
        if p < 10 {
            let t = max(0.1, (p * 10).rounded(.down) / 10)
            return (t == t.rounded(.down) ? String(Int(t)) : String(t)) + "%"
        }
        return "\(min(99, Int(p)))%"
    }

    static func verses(_ n: Int) -> String { n == 1 ? "1 verse" : "\(n.formatted()) verses" }
    static func days(_ n: Int) -> String { n == 1 ? "1 day" : "\(n.formatted()) days" }
}
