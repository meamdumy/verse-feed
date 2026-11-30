import Foundation

// What Shuffle shows: a port of the Android app's Tags, Algorithm and ShuffleFeed.

/// What each verse is about: its messages, its speakers, and Old or New Testament.
/// Read from tags.txt. The tags belong to the verse, so both translations share them.
final class Tags {
    /// Room for the most tags a verse can have: messages, speakers, one testament.
    static let perVerse = 9

    /// Tag names: the messages, then the speakers, then the two testaments.
    let names: [String]
    let messages: Int
    let oldTestament: Int
    /// The verses that have each tag.
    let lists: [[Int32]]
    /// Verse i's tags are of[i * perVerse] onwards; -1 fills the places left over.
    private let of: [Int16]
    private let book: [Int]

    init(_ body: String, book: [Int], verse: [Int], chapterStart: [[Int]]) {
        let per = Tags.perVerse, n = book.count
        var tags = [Int16](repeating: -1, count: n * per)
        var all: [String] = []
        var m = 0, b = -1
        var code = Substring("")
        for line in body.split(whereSeparator: { $0 == "\n" || $0 == "\r\n" || $0 == "\r" }) {
            if line.hasPrefix("#") { continue }
            if line.hasPrefix("M ") || line.hasPrefix("S ") {
                all += line.dropFirst(2).split(separator: "|").map(String.init)
                if line.hasPrefix("M ") { m = all.count }
                continue
            }
            let part = line.split(separator: " ")
            guard part.count > 2, let c = Int(part[1]) else { continue }
            if part[0] != code { code = part[0]; b += 1 }
            guard b < chapterStart.count, c <= chapterStart[b].count, chapterStart[b][c - 1] >= 0 else { continue }
            let start = chapterStart[b][c - 1]
            var end = n
            if c < chapterStart[b].count { end = chapterStart[b][c] }
            else if b + 1 < chapterStart.count, let first = chapterStart[b + 1].first { end = first }
            for i in start..<end where verse[i] + 1 < part.count {
                // "3.12/0" = messages 3 and 12, speaker 0
                var at = i * per, add = 0, value = -1
                for ch in part[verse[i] + 1].utf8 {
                    if ch >= 48 && ch <= 57 { value = (value < 0 ? 0 : value * 10) + Int(ch) - 48; continue }
                    if value >= 0 { tags[at] = Int16(value + add); at += 1; value = -1 }
                    if ch == 47 { add = m }
                }
                if value >= 0 { tags[at] = Int16(value + add) }
            }
        }
        messages = m
        oldTestament = all.count
        all += ["Old Testament", "New Testament"]
        var lists = [[Int32]](repeating: [], count: all.count)
        for i in 0..<n {
            var at = i * per
            while tags[at] >= 0 { at += 1 }
            tags[at] = Int16(oldTestament + (book[i] < Bible.oldTestamentCount ? 0 : 1))
            for k in (i * per)...at { lists[Int(tags[k])].append(Int32(i)) }
        }
        names = all
        of = tags
        self.lists = lists
        self.book = book
    }

    /// The k-th tag of a verse (k from 0 to perVerse - 1), or -1 when it has fewer.
    func get(_ verse: Int, _ k: Int) -> Int { Int(of[verse * Tags.perVerse + k]) }

    func all(_ verse: Int) -> [Int] {
        var out: [Int] = []
        for k in 0..<Tags.perVerse {
            let t = get(verse, k)
            if t < 0 { break }
            out.append(t)
        }
        return out
    }

    func bookOf(_ verse: Int) -> Int { book[verse] }
}

/// Chooses the verses of Shuffle from what you like. Liking a verse gives one point to each of its
/// tags. With enough points, Shuffle leans towards the tags that have the most; every fifth verse
/// stays random, so a change of interest is noticed.
///
/// Only the newest likes count, as many as fit in `maxPoints`: the points always follow from the
/// list of likes, and the ones marked longest ago drop out first.
final class Algorithm {
    /// Below this many points Shuffle is completely random.
    static let minPoints = 20
    static let maxPoints = 150
    /// A verse isn't shown again within this many verses.
    static let span = 20
    /// Every fifth verse is random.
    static let randomEvery = 5

    private static let closeness = 9 // how strongly close matches are preferred over looser ones
    private static let rare = 60.0 // a tag on fewer verses than this leads less often
    private static let recent = 100 // how many verses back the balance between tags is kept
    private static let lead = 0.2, aim = 0.3, slack = 0.3 // some chance for all, whatever the balance says
    private static let shown = 0.1, saved = 0.1 // less likely each time it was shown, and when it's saved
    private static let sameBook = 0.25, lastFew = 4 // the same for a book on screen within the last few verses

    let tags: Tags
    private let random: () -> Double
    private var points: [Int]
    private(set) var total = 0
    private var counted: [Int] = [] // the likes whose points count, newest first
    private var balance: [Double], behind: [Double]

    init(_ tags: Tags, random: @escaping () -> Double = { Double.random(in: 0..<1) }) {
        self.tags = tags
        self.random = random
        points = Array(repeating: 0, count: tags.names.count)
        balance = Array(repeating: 0, count: tags.names.count)
        behind = balance
    }

    /// Recounts the points. `likes` are verse indices, most recently liked first.
    func setLikes(_ likes: [Int]) {
        points = Array(repeating: 0, count: points.count)
        total = 0
        counted = []
        for v in likes {
            let t = tags.all(v)
            if total + t.count > Algorithm.maxPoints { break } // this one and all older ones have dropped out
            for k in t { points[k] += 1 }
            total += t.count
            counted.append(v)
        }
    }

    func pointsOf(_ tag: Int) -> Int { points[tag] }

    /// True when the verse at this place in Shuffle (counted from 0) is chosen from your likes.
    func chooses(_ place: Int) -> Bool {
        total >= Algorithm.minPoints && place % Algorithm.randomEvery != Algorithm.randomEvery - 1
    }

    /// A verse that fits. First one of the likes that still hold points is drawn, so each tag is
    /// aimed at as often as it has points; then a verse, the likelier the closer its tags are to
    /// that like's. So the tags with the most points show the most, and the closest matches come
    /// up most, though not only the perfect ones. Nil if every match was shown just now.
    func choose(_ h: ShuffleFeed) -> Int? {
        weigh(h)
        let wantedVerse = draw(counted) { Algorithm.aim + self.lag($0) }
        let wanted = tags.all(wantedVerse)
        // The tag it must have: one of the messages or speakers (the last tag is the testament).
        let leadTag = draw(Array(wanted.dropLast())) { Algorithm.lead * self.common($0) + self.behind[$0] }
        var books = [Bool](repeating: false, count: 128)
        for k in 0..<Algorithm.lastFew {
            let v = h.back(k)
            if v < 0 { break }
            books[tags.bookOf(v)] = true
        }
        let list = tags.lists[leadTag]
        var chance = [Double](repeating: 0, count: list.count)
        var run = 0.0
        for x in 0..<list.count {
            let i = Int(list[x])
            var same = 0, n = 0
            var w = 1.0
            while n < Tags.perVerse {
                let t = tags.get(i, n)
                if t < 0 { break }
                w *= balance[t]
                for k in wanted where k == t { same += 1 }
                n += 1
            }
            if !h.justShown(i) {
                let close = Double(same) / Double(wanted.count + n - same) // 1 = the same tags
                for _ in 0..<Algorithm.closeness { w *= close }
                for _ in 0..<h.timesShown(i) { w *= Algorithm.shown }
                if h.liked(i) { w *= Algorithm.saved }
                if books[tags.bookOf(i)] { w *= Algorithm.sameBook }
                run += w
            }
            chance[x] = run
        }
        if run <= 0 { return nil }
        let pick = random() * run
        var lo = 0, hi = list.count - 1 // the first verse whose running total passes the pick
        while lo < hi {
            let mid = (lo + hi) / 2
            if chance[mid] > pick { hi = mid } else { lo = mid + 1 }
        }
        return Int(list[lo])
    }

    /// Compares how often each tag came up lately with how often its points ask for. Tags that are
    /// ahead are held back, and tags that are behind are aimed at more.
    private func weigh(_ h: ShuffleFeed) {
        var seen = [Double](repeating: 0, count: points.count)
        var n = 0
        while n < Algorithm.recent {
            let v = h.back(n)
            if v < 0 { break }
            for t in tags.all(v) { seen[t] += 1 }
            n += 1
        }
        let share = Double(n) * (1 - 1 / Double(Algorithm.randomEvery)) / Double(counted.count)
        for t in 0..<points.count {
            let due = Double(points[t]) * share
            let late = max(0, due - seen[t])
            behind[t] = late * late * common(t) // the further behind, the more it matters
            let b = min(3, (due + Algorithm.slack) / (seen[t] + Algorithm.slack))
            balance[t] = b * b * b * b
        }
    }

    /// One of `list`, each as likely as its weight.
    private func draw(_ list: [Int], _ weight: (Int) -> Double) -> Int {
        var sum = 0.0
        for x in list { sum += weight(x) }
        var at = random() * sum
        for x in list {
            at -= weight(x)
            if at < 0 { return x }
        }
        return list[list.count - 1]
    }

    private func lag(_ verse: Int) -> Double {
        var sum = 0.0
        for t in tags.all(verse).dropLast() { sum += behind[t] }
        return sum
    }

    /// 1, or less for a tag on only a few verses: those few would keep coming back.
    private func common(_ tag: Int) -> Double { min(1, Double(tags.lists[tag].count) / Algorithm.rare) }
}

/// The endless list of verses in Shuffle. Verses you have seen keep their places, so swiping back
/// works; the ones ahead are made as you get to them, and made anew when your likes change.
final class ShuffleFeed {
    /// How many of the verses you have seen are remembered.
    static let remember = 300

    private let algorithm: Algorithm
    private let order: [Int] // every verse in a random order, for the random places
    let first: Int // place of verses[0], counted from the very first verse of Shuffle
    private var verses: [Int] = []
    private var before: [Int] = [] // how much of `order` was used up before each place
    private var used: Int
    private(set) var seen: Int // the furthest place reached
    private var shown: [Int: Int] = [:] // verse -> times among the last `remember`
    private var likedSet: Set<Int> = []

    /// `kept`: the verses seen so far, the first one at place `first`; `used`: how much of the
    /// random order is used up.
    init(_ algorithm: Algorithm, order: [Int], first: Int, kept: [Int], used: Int) {
        self.algorithm = algorithm
        self.order = order
        self.first = first
        self.used = used
        seen = max(first, first + kept.count - 1)
        for v in kept { add(v, used) }
        if verses.isEmpty { make() }
    }

    /// How much of the random order the verses seen have used up.
    var usedBySeen: Int { seen + 1 < first + verses.count ? before[seen + 1 - first] : used }

    /// The verse at a place; makes it if it's the next one.
    func at(_ place: Int) -> Int {
        while place >= first + verses.count { make() }
        return verses[place - first]
    }

    /// Call when a place comes on screen: from then on it stays as it is.
    func reached(_ place: Int) {
        _ = at(place)
        seen = max(seen, place)
    }

    /// New likes (verse indices, newest first): the verses not seen yet are chosen again.
    func setLikes(_ likes: [Int]) {
        algorithm.setLikes(likes)
        likedSet = Set(likes)
        while first + verses.count > seen + 1 {
            used = before.removeLast()
            count(verses.removeLast(), -1)
            if verses.count >= ShuffleFeed.remember { count(verses[verses.count - ShuffleFeed.remember], 1) }
        }
    }

    private func make() {
        let was = used
        var v = algorithm.chooses(first + verses.count) ? algorithm.choose(self) : nil
        while v == nil {
            let next = order[used % order.count]
            used += 1
            if !justShown(next) { v = next }
        }
        add(v ?? 0, was)
    }

    private func add(_ v: Int, _ was: Int) {
        verses.append(v)
        before.append(was)
        count(v, 1)
        if verses.count > ShuffleFeed.remember { count(verses[verses.count - 1 - ShuffleFeed.remember], -1) } // long enough ago
    }

    private func count(_ v: Int, _ change: Int) {
        let n = (shown[v] ?? 0) + change
        if n > 0 { shown[v] = n } else { shown.removeValue(forKey: v) }
    }

    // MARK: what the algorithm asks

    func justShown(_ v: Int) -> Bool {
        for k in max(0, verses.count - Algorithm.span)..<verses.count where verses[k] == v { return true }
        return false
    }

    /// The verse n places before the one being chosen (0 = the last one), or -1.
    func back(_ n: Int) -> Int { n < verses.count ? verses[verses.count - 1 - n] : -1 }

    func timesShown(_ v: Int) -> Int { shown[v] ?? 0 }

    func liked(_ v: Int) -> Bool { likedSet.contains(v) }
}

#if DEBUG
extension Algorithm {
    /// The checks the Android and web versions go through, run on the device by the UI tests.
    static func selfTest(_ b: Bible) -> String {
        let t = b.tags, n = b.count
        func tag(_ s: String) -> Int { t.names.firstIndex(of: s) ?? -1 }
        func has(_ v: Int, _ g: Int) -> Bool { t.all(v).contains(g) }
        // Tags: at least 3 for every verse, none joined by "and", and some known ones are right.
        if t.names.contains(where: { $0.contains(" and ") }) { return "joined tag" }
        for i in 0..<n { let c = t.all(i).count; if c < 3 || c >= Tags.perVerse { return "count \(b.ref(i)) \(c)" } }
        guard let j = b.indexOf(42, 3, 16), let g = b.indexOf(0, 1, 1), let r = b.indexOf(65, 22, 21),
              let ps = b.indexOf(18, 23, 1) else { return "lookup" }
        let names = { (v: Int) in t.all(v).map { t.names[$0] }.joined(separator: ",") }
        guard names(j) == "God\u{2019}s Love,Eternal Life,Jesus,New Testament" else { return names(j) }
        guard names(g) == "Creation,God\u{2019}s Power,Narrator,Old Testament" else { return names(g) }
        guard names(ps) == "God\u{2019}s Provision,Guidance,David,Old Testament" else { return names(ps) }
        guard names(r).hasSuffix("John,New Testament") else { return names(r) }
        var rng = SplitMix64(seed: 42)
        let rnd = { Double.random(in: 0..<1, using: &rng) }
        var order = Array(0..<n)
        var orng = SplitMix64(seed: 7)
        order.shuffle(using: &orng)

        // Below 20 points: the random order. From 20: on, except every fifth.
        let a = Algorithm(t, random: rnd), f = ShuffleFeed(a, order: order, first: 0, kept: [], used: 0)
        let fours = order.filter { t.all($0).count == 4 }
        f.setLikes(Array(fours.prefix(4)))
        guard a.total == 16 else { return "16: \(a.total)" }
        for i in 0..<60 { f.reached(i); if f.at(i) != order[i] { return "random at \(i)" } }
        f.setLikes(Array(fours.prefix(5)))
        guard a.total == 20, a.chooses(60), !a.chooses(64), a.chooses(65) else { return "20: \(a.total)" }

        // Never above 150; the newest likes are the ones that count.
        var many: [Int] = []
        for i in 0..<120 {
            many.insert(order[i * 7], at: 0)
            a.setLikes(many)
            if a.total > 150 || (i > 60 && a.total < 143) { return "cap \(a.total)" }
        }
        var sum = 0
        for v in many { let c = t.all(v).count; if sum + c > 150 { break }; sum += c }
        guard sum == a.total else { return "oldest" }

        // A reader who likes one thing, then another.
        let love = tag("God\u{2019}s Love"), war = tag("War")
        let x = Algorithm(t, random: rnd), feed = ShuffleFeed(x, order: order, first: 0, kept: [], used: 0)
        var likes: [Int] = t.lists[love].shuffledBy(3).prefix(40).map { Int($0) }
        feed.setLikes(likes)
        var seq: [Int] = []
        var hits = [0, 0, 0, 0], q = 0
        for i in 0..<600 {
            if i == 300 { likes = t.lists[war].shuffledBy(4).prefix(40).map { Int($0) } + likes; feed.setLikes(likes) }
            feed.reached(i)
            let v = feed.at(i)
            for k in max(0, seq.count - 20)..<seq.count where seq[k] == v { return "repeat at \(i)" }
            seq.append(v)
            if has(v, love) { hits[i < 300 ? 0 : 2] += 1 }
            if has(v, war) { hits[i < 300 ? 1 : 3] += 1 }
            if i % 5 == 4 {
                while q < n && order[q] != v { q += 1 }
                if q >= n { return "fifth at \(i)" }
            }
        }
        guard hits[0] > 150, hits[1] < 25, hits[3] > 150, hits[2] < 25 else { return "learning \(hits)" }
        for i in 0..<600 where feed.at(i) != seq[i] { return "moved" }

        // Leaving and coming back.
        let from = feed.seen - 299
        let kept = (from...feed.seen).map { feed.at($0) }
        let again = ShuffleFeed(Algorithm(t, random: rnd), order: order, first: from, kept: kept, used: feed.usedBySeen)
        again.setLikes(likes)
        guard again.seen == feed.seen, again.at(from) == seq[from], again.at(feed.seen) == seq[feed.seen] else { return "back" }
        for i in 0..<100 {
            again.reached(600 + i)
            let v = again.at(600 + i)
            for k in max(0, seq.count - 20)..<seq.count where seq[k] == v { return "repeat after \(i)" }
            seq.append(v)
        }
        // Tags with more points come up more.
        var counts = [Int](repeating: 0, count: t.names.count)
        for v in seq.suffix(300) { for k in t.all(v) { counts[k] += 1 } }
        let top = (0..<t.messages).max { x.pointsOf($0) < x.pointsOf($1) } ?? 0
        let most = (0..<t.messages).max { counts[$0] < counts[$1] } ?? 0
        guard x.pointsOf(top) - x.pointsOf(most) <= 2 else { return "top \(t.names[top]) \(t.names[most])" }
        // Un-liking everything: random again.
        again.setLikes([])
        let p = again.seen + 1
        again.reached(p)
        guard let o = order.firstIndex(of: again.at(p)) else { return "off" }
        for i in 1..<20 { again.reached(p + i); if again.at(p + i) != order[o + i] { return "off \(i)" } }
        return "ok"
    }
}

private extension Array {
    func shuffledBy(_ seed: UInt64) -> [Element] {
        var rng = SplitMix64(seed: seed)
        return shuffled(using: &rng)
    }
}
#endif
