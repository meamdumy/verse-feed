import SwiftUI

/// The streak's flame, warm on the dark looks and violet on the light one.
private func flameColor(_ light: Bool) -> Color {
    light ? Accent.b : Color(red: 0xFD / 255, green: 0xBA / 255, blue: 0x74 / 255)
}

/// A rounded progress bar: a track, filled from the left with a gradient. It can fill up as it appears.
struct MeterBar: View {
    @EnvironmentObject var app: AppState
    let share: Double
    let height: CGFloat
    var delay: Double? = nil // nil: shown at once
    @State private var shown: Double = 0

    var body: some View {
        let light = app.theme.isLight
        let fill = LinearGradient(colors: light ? [Accent.a, Accent.b]
                                    : [Color(red: 0xC4 / 255, green: 0xB5 / 255, blue: 0xFD / 255),
                                       Color(red: 0xF2 / 255, green: 0xF1 / 255, blue: 0xF6 / 255)],
                                  startPoint: .leading, endPoint: .trailing)
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(app.ui.track)
                Capsule().fill(fill).frame(width: share > 0 ? max(g.size.width * shown, height * shown / share) : 0) // a sliver once there's anything
            }
        }
        .frame(height: height)
        .clipShape(Capsule())
        .onAppear {
            guard let delay, share > 0, !UIAccessibility.isReduceMotionEnabled else { shown = share; return }
            withAnimation(.timingCurve(0.25, 0.8, 0.35, 1, duration: 0.52).delay(delay)) { shown = share }
        }
        .onChange(of: share) { _, s in shown = s }
        .accessibilityHidden(true)
    }
}

/// The streak, beside the gear: a flame and the days in a row.
struct StreakPill: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var tracker: Tracker

    var body: some View {
        let c = app.ui, n = tracker.streak
        Button { app.go(.streak, from: .trailing) } label: {
            HStack(spacing: 5) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 17))
                    .foregroundStyle(flameColor(app.theme.isLight))
                    .symbolEffect(.bounce, value: n)
                Text("\(n)").font(.system(size: 17, weight: .bold)).foregroundStyle(c.text)
                    .contentTransition(.numericText())
            }
            .padding(.leading, 12).padding(.trailing, 15)
            .frame(height: 44)
            .background(Capsule().fill(c.surface))
            .overlay(Capsule().stroke(c.stroke, lineWidth: 1))
        }
        .buttonStyle(BounceStyle())
        .accessibilityLabel("Streak: \(Tracker.days(n))")
    }
}

/// Under Continue reading: how much of the Bible you've read.
struct ProgressTile: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var tracker: Tracker
    let bible: Bible

    var body: some View {
        let c = app.ui
        let read = tracker.total(bible), p = Tracker.percent(read, bible.count)
        Button { app.go(.stats, from: .trailing) } label: {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(p).font(.system(size: 22, weight: .bold)).foregroundStyle(c.text)
                    Text("of the Bible").font(.system(size: 12, weight: .bold)).foregroundStyle(c.subtext)
                }
                MeterBar(share: Double(read) / Double(bible.count), height: 6)
            }
            .padding(.horizontal, 18).padding(.vertical, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(c.surface))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(c.stroke, lineWidth: 1))
        }
        .buttonStyle(BounceStyle())
        .accessibilityLabel("Statistics: \(p) of the Bible read")
    }
}

/// Beside each verse's heart and Share: the info button, which opens the notes on the verse.
struct VerseInfoButton: View {
    let colors: FeedColors
    let light: Bool
    let open: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "info.circle")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(open ? (light ? Color.white : Color(red: 0.114, green: 0.125, blue: 0.145)) : colors.text)
                .frame(width: 35, height: 35)
                .background(Circle().fill(open ? colors.text : colors.pill))
                .animation(.easeOut(duration: 0.2), value: open)
        }
        .buttonStyle(BounceStyle())
        .accessibilityLabel("Notes")
        .accessibilityValue(open ? "Open" : "Closed")
    }
}

private struct Card<Content: View>: View {
    @EnvironmentObject var app: AppState
    var radius: CGFloat = 20
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous)) // nothing shows outside it while it grows
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(app.ui.surface))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).stroke(app.ui.stroke, lineWidth: 1))
    }
}

/// A month at a time, newest first, with the days you opened the app filled in.
struct StreakScreen: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var tracker: Tracker
    @State private var shown = false

    var body: some View {
        let n = tracker.streak
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BrowseHeader(title: "Streak", subtitle: n > 0 ? "\(Tracker.days(n)) in a row" : "Open the app each day to start one",
                             showBack: true)
                HStack(spacing: 8) {
                    stat("\(n)", "Current")
                    stat("\(tracker.longest)", "Longest")
                    stat(tracker.daysOpened.formatted(), "Days opened")
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4).padding(.bottom, 6)
                .popIn(shown, delay: 0.07)
                ForEach(Array(months.enumerated()), id: \.offset) { k, m in
                    MonthCard(tracker: tracker, year: m.year, month: m.month, picked: $picked, dir: $pickDir)
                        .padding(.vertical, 6)
                        .popIn(shown || k >= 6, delay: 0.11 + Double(min(k, 5)) * 0.045)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, BottomBar.contentInset + 16)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            tracker.flush() // today's time so far
            shown = true
        }
    }

    @State private var picked: Int? // the day whose details are open
    @State private var pickDir: CGFloat = 1 // 1: the last day picked was later than the one before

    /// This month back to the month of the first day opened.
    private var months: [(year: Int, month: Int)] {
        let now = Tracker.parts(Tracker.today), first = Tracker.parts(tracker.firstDay)
        var out: [(year: Int, month: Int)] = []
        var y = now.year, m = now.month
        while y > first.year || (y == first.year && m >= first.month) {
            out.append((y, m))
            m -= 1
            if m == 0 { m = 12; y -= 1 }
        }
        return out
    }

    private func stat(_ value: String, _ label: String) -> some View {
        let c = app.ui
        return Card(radius: 18) {
            VStack(spacing: 2) {
                Text(value).font(.system(size: 22, weight: .bold)).foregroundStyle(c.text)
                Text(label).font(.system(size: 12, weight: .bold)).foregroundStyle(c.subtext)
            }
            .padding(.vertical, 14).padding(.horizontal, 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityElement(children: .combine)
    }
}

/// One month of the streak calendar, Sunday first: days in a row are joined by a band, today has a
/// ring, and days still to come are faint.
private struct MonthCard: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var tracker: Tracker
    let year: Int
    let month: Int
    @Binding var picked: Int?
    @Binding var dir: CGFloat

    var body: some View {
        let c = app.ui
        let first = Tracker.number(year, month, 1)
        let count = Tracker.number(month == 12 ? year + 1 : year, month == 12 ? 1 : month + 1, 1) - first
        let start = ((first + 4) % 7 + 7) % 7 // 1 January 1970 was a Thursday; Sunday = 0
        let today = Tracker.today
        let title = DateComponents(calendar: .current, year: year, month: month, day: 1).date?
            .formatted(.dateTime.month(.wide).year()) ?? "\(month)/\(year)"
        let opened = (0..<count).filter { tracker.opened(first + $0) }.map { String($0 + 1) }
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text(title).font(.system(size: 16, weight: .bold)).foregroundStyle(c.text).padding(.horizontal, 4)
                    .accessibilityLabel(title + ": " + (opened.isEmpty ? "no days opened" : "opened on " + opened.joined(separator: ", ")))
                Grid(horizontalSpacing: 0, verticalSpacing: 4) {
                    GridRow {
                        ForEach(0..<7, id: \.self) { i in
                            Text(Calendar.current.veryShortStandaloneWeekdaySymbols[i])
                                .font(.system(size: 12, weight: .bold)).foregroundStyle(c.subtext)
                                .frame(maxWidth: .infinity)
                                .padding(.bottom, 4)
                        }
                    }
                    ForEach(0..<(start + count + 6) / 7, id: \.self) { row in
                        GridRow {
                            ForEach(0..<7, id: \.self) { col in
                                let i = row * 7 + col - start
                                if i >= 0 && i < count {
                                    day(i, col: col, first: first, count: count, today: today)
                                } else {
                                    Color.clear.frame(height: 38)
                                }
                            }
                        }
                    }
                }
                .accessibilityElement(children: .contain)
                if let p = picked, p >= first, p < first + count {
                    // The card opens like a drawer first; the day's numbers come in once it has nearly
                    // finished, and go before it closes. Another day in the same month keeps the details
                    // where they are and changes only what they say (see DayDetails).
                    DayDetails(tracker: tracker, day: p, dir: dir)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(.asymmetric(
                        insertion: AnyTransition.opacity.combined(with: .offset(y: -6))
                            .animation(.easeOut(duration: 0.2).delay(0.16)),
                        removal: AnyTransition.opacity.animation(.easeIn(duration: 0.1))))
                }
            }
            .padding(.horizontal, 12).padding(.top, 16).padding(.bottom, 12)
        }
    }

    @ViewBuilder
    private func day(_ i: Int, col: Int, first: Int, count: Int, today: Int) -> some View {
        let d = first + i
        if tracker.opened(d) {
            Button {
                if let p = picked, p != d, p >= first, p < first + count {
                    // Another day in this month. The direction is set first, on its own, so the text
                    // that's leaving slides out the right way too; then the day changes.
                    dir = d > p ? 1 : -1
                    DispatchQueue.main.async {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) { picked = d }
                    }
                } else {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) { picked = picked == d ? nil : d }
                }
            } label: {
                dayFace(i, col: col, first: first, count: count, today: today)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Tracker.label(d))
            .accessibilityAddTraits(picked == d ? .isSelected : [])
        } else {
            dayFace(i, col: col, first: first, count: count, today: today).accessibilityHidden(true)
        }
    }

    private func dayFace(_ i: Int, col: Int, first: Int, count: Int, today: Int) -> some View {
        let c = app.ui, d = first + i, on = tracker.opened(d), isToday = d == today
        let left = on && col > 0 && i > 0 && tracker.opened(d - 1)
        let right = on && col < 6 && i < count - 1 && tracker.opened(d + 1)
        let band = Accent.b.opacity(0.35)
        return ZStack {
            if left || right {
                HStack(spacing: 0) {
                    Rectangle().fill(left ? band : .clear)
                    Rectangle().fill(right ? band : .clear)
                }
                .frame(height: 34)
            }
            if on { Circle().fill(Accent.gradient).frame(width: 34, height: 34).scaleEffect(picked == d ? 1.14 : 1) }
            if isToday {
                if on {
                    Circle().strokeBorder(Color.white, lineWidth: 1.6).frame(width: 34, height: 34)
                    Circle().strokeBorder(c.text, lineWidth: 1.6).frame(width: 37.2, height: 37.2)
                } else {
                    Circle().strokeBorder(c.text, lineWidth: 1.6).frame(width: 34, height: 34)
                }
            }
            Text("\(i + 1)")
                .font(.system(size: 14, weight: on || isToday ? .bold : .regular))
                .foregroundStyle(on ? Color.white : c.text)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 38)
        .opacity(d > today ? 0.35 : 1)
    }
}

/// Under a month: what you read on a day, how far through the Bible you were by then, and how long
/// you spent in the app. On another day the tiles stay put: the text in each, and the date above them,
/// slides and shrinks out one way as the new day's slides and grows in from the other (dir 1: a later
/// day, from the right).
private struct DayDetails: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var tracker: Tracker
    let day: Int
    let dir: CGFloat

    var body: some View {
        let c = app.ui, o = tracker.dayStats(day), count = app.bible?.count ?? 1
        let percent = Tracker.percent(o.all, count), time = Tracker.duration(o.seconds)
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .leading) {
                Text(Tracker.label(day)).font(.system(size: 13, weight: .bold)).foregroundStyle(c.subtext).padding(.horizontal, 4)
                    .id(day)
                    .transition(slide(anchor: .leading))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .clipped()
            HStack(spacing: 8) {
                tile(o.verses.formatted(), o.verses == 1 ? "verse read" : "verses read")
                tile(percent, "through the Bible")
                tile(time, "in the app")
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(Tracker.label(day)): \(o.verses) verses read, \(percent) through the Bible, \(time) in the app")
    }

    /// The old day's text slides out one way as the new day's slides in from the other. Each zooms as it
    /// slides (out: shrinking, in: growing), and the new one starts a little later, so the two never sit
    /// on top of each other. The fade starts at once (it would seem to blink out if it faded only at the
    /// end of the slide).
    private func slide(anchor: UnitPoint) -> AnyTransition {
        let shift: CGFloat = UIAccessibility.isReduceMotionEnabled ? 0 : 60
        return .asymmetric(
            insertion: AnyTransition.offset(x: dir * shift).combined(with: .scale(scale: 0.5, anchor: anchor)).combined(with: .opacity)
                .animation(.timingCurve(0.2, 0, 0, 1, duration: 0.3).delay(0.09)),
            removal: AnyTransition.offset(x: -dir * shift).combined(with: .scale(scale: 0.5, anchor: anchor))
                .animation(.timingCurve(0.4, 0, 1, 1, duration: 0.2))
                .combined(with: AnyTransition.opacity.animation(.timingCurve(0, 0, 0.4, 1, duration: 0.18))))
    }

    private func tile(_ value: String, _ label: String) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return ZStack {
            VStack(spacing: 2) {
                Text(value).font(.system(size: 20, weight: .bold)).foregroundStyle(app.ui.text).lineLimit(1).minimumScaleFactor(0.7)
                Text(label).font(.system(size: 12, weight: .bold)).foregroundStyle(app.ui.subtext).multilineTextAlignment(.center)
            }
            .id(day)
            .transition(slide(anchor: .center))
        }
        .padding(.vertical, 14).padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(shape.fill(app.ui.track))
        .clipShape(shape)
    }
}

/// Your recap (a week up to all time), your favourite topics, and how much of the Bible you've read.
struct StatsScreen: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var tracker: Tracker
    let bible: Bible
    @State private var shown = false
    @State private var range = 0 // which of StatsScreen.days

    static let days = [7, 30, 182, 365, 0] // 0: all time
    static let names = ["Week", "Month", "6 months", "Year", "All time"]

    var body: some View {
        let c = app.ui, tags = bible.tags
        let total = tracker.total(bible), per = tracker.books(bible)
        let fav = Array(app.topicCounts(bible).prefix(5))
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BrowseHeader(title: "Statistics", subtitle: "What you\u{2019}ve read, saved and written", showBack: true)

                section("Recap")
                Card {
                    VStack(alignment: .leading, spacing: 0) {
                        Segmented(options: StatsScreen.names, selected: range) { i in
                            range = i
                            app.defaults.set(StatsScreen.days[i], forKey: "recap_days")
                        }
                        RecapBody(recap: Recap(app: app, bible: bible, days: StatsScreen.days[range]))
                            .id(range)
                            .transition(.opacity.combined(with: .offset(y: -4)))
                    }
                    .padding(12)
                }
                .padding(.vertical, 6)
                .popIn(shown, delay: 0.07)

                section("Favorite topics")
                if fav.isEmpty {
                    Text("Save verses or write notes, and the topics you come back to most show here.")
                        .font(.system(size: 14)).foregroundStyle(c.subtext)
                        .padding(.horizontal, 4)
                        .popIn(shown, delay: 0.1)
                }
                ForEach(Array(fav.enumerated()), id: \.offset) { k, f in
                    Button { app.openTopic(f.tag) } label: {
                        barRow(tags.names[f.tag], value: f.count.formatted(), strong: true, more: false,
                               share: Double(f.count) / Double(fav[0].count), delay: 0.18 + Double(k) * 0.03)
                    }
                    .buttonStyle(BounceStyle())
                    .padding(.vertical, 4)
                    .popIn(shown, delay: 0.1 + Double(k) * 0.03)
                    .accessibilityLabel("\(tags.names[f.tag]): \(Tracker.verses(f.count))")
                }

                section("Bible progress")
                Card {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(Tracker.percent(total, bible.count)).font(.system(size: 34, weight: .bold)).foregroundStyle(c.text)
                            Text("of the Bible").font(.system(size: 14, weight: .bold)).foregroundStyle(c.subtext)
                        }
                        MeterBar(share: Double(total) / Double(bible.count), height: 10, delay: 0.3)
                            .padding(.top, 12)
                        Text("\(total.formatted()) of \(bible.count.formatted()) verses read")
                            .font(.system(size: 13, weight: .bold)).foregroundStyle(c.subtext)
                            .padding(.top, 10)
                    }
                    .padding(.horizontal, 12).padding(.top, 16).padding(.bottom, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 6)
                .popIn(shown, delay: 0.25)
                ForEach(0..<2, id: \.self) { t in
                    let r = t == 0 ? 0..<Bible.oldTestamentCount : Bible.oldTestamentCount..<Bible.names.count
                    let s = per[r].reduce((0, 0)) { (acc: (Int, Int), o: (read: Int, all: Int)) in (acc.0 + o.read, acc.1 + o.all) }
                    let label = t == 0 ? "Old Testament" : "New Testament", p = Tracker.percent(s.0, s.1)
                    Button { app.go(.testament(t), from: .trailing) } label: {
                        barRow(label, value: p, strong: s.0 > 0, more: true, share: s.1 > 0 ? Double(s.0) / Double(s.1) : 0,
                               delay: 0.36 + Double(t) * 0.03)
                    }
                    .buttonStyle(BounceStyle())
                    .padding(.vertical, 4)
                    .popIn(shown, delay: 0.28 + Double(t) * 0.03)
                    .accessibilityLabel("\(label): \(p) read")
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, BottomBar.contentInset + 16)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            let saved = app.defaults.object(forKey: "recap_days") == nil ? 7 : app.defaults.integer(forKey: "recap_days")
            range = StatsScreen.days.firstIndex(of: saved) ?? 0
            tracker.flush() // today's time so far (once: it updates the tracker, which redraws this page)
            shown = true
        }
    }

    private func section(_ s: String) -> some View {
        Text(s.uppercased())
            .font(.system(size: 12, weight: .bold)).tracking(1.2)
            .foregroundStyle(app.ui.subtext)
            .padding(.top, 16).padding(.bottom, 8).padding(.leading, 4)
    }

    private func barRow(_ name: String, value: String, strong: Bool, more: Bool, share: Double, delay: Double) -> some View {
        let c = app.ui
        return Card(radius: 16) {
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Text(name).font(.system(size: 15, weight: .bold)).foregroundStyle(c.text)
                    Spacer()
                    Text(value).font(.system(size: 14, weight: strong ? .bold : .regular))
                        .foregroundStyle(strong ? c.text : c.subtext)
                    if more { Text("\u{203A}").font(.system(size: 20)).foregroundStyle(c.subtext).padding(.leading, 10) }
                }
                MeterBar(share: share, height: 6, delay: delay)
            }
            .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 13)
        }
    }
}

/// What you did in the last n days, today included (0: since you started).
struct Recap {
    var opened = 0, read = 0, seconds = 0, best = 0, saved = 0, notes = 0
    var topics: [(tag: Int, count: Int)] = []
    let days: Int

    init(app: AppState, bible: Bible, days n0: Int) {
        days = n0
        let t = app.tracker, today = Tracker.today
        let all = n0 == 0
        let n = all ? today - min(t.firstDay, t.firstLogDay) + 1 : n0
        let first = today - n + 1
        var run = 0
        for d in first...today {
            let o = t.dayStats(d)
            read += o.verses
            seconds += o.seconds
            if t.opened(d) { opened += 1; run += 1; best = max(best, run) } else { run = 0 }
        }
        let from: Int64 = all ? 0 : Int64(Tracker.date(first).timeIntervalSince1970 * 1000)
        saved = app.likes.saved.values.filter { $0 >= from }.count
        notes = app.myNotes.all.filter { $0.at >= from }.count
        topics = Array(app.topicViews.since(all ? 0 : first).prefix(3))
    }
}

/// The recap's numbers; a new pick fades them in.
private struct RecapBody: View {
    @EnvironmentObject var app: AppState
    let recap: Recap

    var body: some View {
        let c = app.ui, r = recap, tags = app.bible?.tags
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                tile(r.opened.formatted(), r.opened == 1 ? "day opened" : "days opened")
                tile(r.read.formatted(), r.read == 1 ? "verse read" : "verses read")
                tile(Tracker.duration(r.seconds), "in the app")
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 12)
            HStack(spacing: 8) {
                tile(r.saved.formatted(), r.saved == 1 ? "verse saved" : "verses saved")
                tile(r.notes.formatted(), r.notes == 1 ? "note written" : "notes written")
                tile(Tracker.days(r.best), "best streak")
            }
            .fixedSize(horizontal: false, vertical: true)
            Text("MOST VIEWED TOPICS")
                .font(.system(size: 12, weight: .bold)).tracking(1.2)
                .foregroundStyle(c.subtext)
                .padding(.top, 6).padding(.leading, 4)
            if r.topics.isEmpty || tags == nil {
                Text("Read a few verses, and the topics you see most show here.")
                    .font(.system(size: 13)).foregroundStyle(c.subtext).padding(.horizontal, 4)
            } else if let tags {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(r.topics, id: \.tag) { t in
                            Button { app.openTopic(t.tag) } label: {
                                Text(tags.names[t.tag])
                                    .font(.system(size: 14, weight: .bold)).foregroundStyle(c.text)
                                    .padding(.horizontal, 16).padding(.vertical, 9)
                                    .background(Capsule().fill(c.surface))
                                    .overlay(Capsule().stroke(c.stroke, lineWidth: 1))
                            }
                            .buttonStyle(BounceStyle())
                        }
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func tile(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: value.count > 7 ? 16 : 20, weight: .bold)).foregroundStyle(app.ui.text)
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.system(size: 12, weight: .bold)).foregroundStyle(app.ui.subtext).multilineTextAlignment(.center)
        }
        .padding(.vertical, 14).padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(app.ui.track))
        .accessibilityElement(children: .combine)
    }
}

/// A testament's books, each with how much of it you've read.
struct TestamentScreen: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var tracker: Tracker
    let bible: Bible
    let which: Int
    @State private var shown = false

    var body: some View {
        let c = app.ui, per = tracker.books(bible)
        let r = which == 0 ? 0..<Bible.oldTestamentCount : Bible.oldTestamentCount..<Bible.names.count
        let s = per[r].reduce((0, 0)) { (acc: (Int, Int), o: (read: Int, all: Int)) in (acc.0 + o.read, acc.1 + o.all) }
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BrowseHeader(title: which == 0 ? "Old Testament" : "New Testament",
                             subtitle: "\(Tracker.percent(s.0, s.1)) read \u{00B7} \(s.0.formatted()) of \(s.1.formatted()) verses", showBack: true)
                ForEach(Array(r), id: \.self) { b in
                    let k = b - r.lowerBound, read = per[b].read, all = per[b].all, p = Tracker.percent(read, all)
                    let delay = 0.07 + Double(min(k, 14)) * 0.022
                    Card(radius: 16) {
                        VStack(alignment: .leading, spacing: 9) {
                            HStack {
                                Text(Bible.names[b]).font(.system(size: 15, weight: .bold)).foregroundStyle(c.text)
                                Spacer()
                                Text(p).font(.system(size: 14, weight: read > 0 ? .bold : .regular))
                                    .foregroundStyle(read > 0 ? c.text : c.subtext)
                            }
                            MeterBar(share: all > 0 ? Double(read) / Double(all) : 0, height: 6, delay: k < 15 ? delay + 0.08 : 0)
                        }
                        .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 13)
                    }
                    .padding(.vertical, 4)
                    .popIn(shown || k >= 15, delay: delay)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(Bible.names[b]): \(p) read")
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

/// The settings line under "Reading progress".
struct ProgressLine: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var tracker: Tracker

    var body: some View {
        if let bible = app.bible {
            let n = tracker.total(bible)
            Text("\(Tracker.verses(n)) read \u{00B7} \(Tracker.percent(n, bible.count)) of the Bible")
                .font(.system(size: 13)).foregroundStyle(app.ui.subtext)
                .padding(.leading, 4)
                .transaction { $0.animation = nil }
        }
    }
}
