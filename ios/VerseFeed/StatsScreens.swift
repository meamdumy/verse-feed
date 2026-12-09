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
        Button { app.go(.progress, from: .trailing) } label: {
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
        .accessibilityLabel("Progress: \(p) of the Bible read")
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
                    MonthCard(tracker: tracker, year: m.year, month: m.month, picked: $picked)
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
                    // finished, and go before it closes.
                    // Another day in the same month swaps only the numbers, in place: the old ones and the
                    // new ones share one spot (a ZStack), so the card never holds both stacked.
                    ZStack(alignment: .topLeading) {
                        DayDetails(tracker: tracker, day: p)
                            .id(p)
                            .transition(.asymmetric(
                                insertion: AnyTransition.opacity.combined(with: .offset(y: -4))
                                    .animation(.easeOut(duration: 0.2).delay(0.1)),
                                removal: AnyTransition.opacity.animation(.easeIn(duration: 0.1))))
                    }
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
                withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) { picked = picked == d ? nil : d }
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
/// you spent in the app.
private struct DayDetails: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var tracker: Tracker
    let day: Int

    var body: some View {
        let c = app.ui, o = tracker.dayStats(day), count = app.bible?.count ?? 1
        let percent = Tracker.percent(o.all, count), time = Tracker.duration(o.seconds)
        VStack(alignment: .leading, spacing: 8) {
            Text(Tracker.label(day)).font(.system(size: 13, weight: .bold)).foregroundStyle(c.subtext).padding(.horizontal, 4)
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

    private func tile(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 20, weight: .bold)).foregroundStyle(app.ui.text).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.system(size: 12, weight: .bold)).foregroundStyle(app.ui.subtext).multilineTextAlignment(.center)
        }
        .padding(.vertical, 14).padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(app.ui.track))
    }
}

/// How much of each book you've read. The bars fill as the page opens.
struct ProgressScreen: View {
    @EnvironmentObject var app: AppState
    @ObservedObject var tracker: Tracker
    let bible: Bible
    @State private var shown = false

    var body: some View {
        let c = app.ui
        let total = tracker.total(bible), per = tracker.books(bible)
        let sum = { (r: Range<Int>) -> (Int, Int) in
            per[r].reduce((0, 0)) { (acc: (Int, Int), o: (read: Int, all: Int)) in (acc.0 + o.read, acc.1 + o.all) }
        }
        let ot = sum(0..<Bible.oldTestamentCount), nt = sum(Bible.oldTestamentCount..<Bible.names.count)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                BrowseHeader(title: "Progress", subtitle: "\(Tracker.verses(total)) of \(bible.count.formatted()) read", showBack: true)
                Card {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(Tracker.percent(total, bible.count)).font(.system(size: 34, weight: .bold)).foregroundStyle(c.text)
                            Text("of the Bible").font(.system(size: 14, weight: .bold)).foregroundStyle(c.subtext)
                        }
                        MeterBar(share: Double(total) / Double(bible.count), height: 10, delay: 0.15)
                            .padding(.top, 12)
                        HStack {
                            Text("Old Testament  " + Tracker.percent(ot.0, ot.1))
                            Spacer()
                            Text("New Testament  " + Tracker.percent(nt.0, nt.1))
                        }
                        .font(.system(size: 13, weight: .bold)).foregroundStyle(c.subtext)
                        .padding(.top, 10)
                    }
                    .padding(.horizontal, 12).padding(.top, 16).padding(.bottom, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 6)
                .popIn(shown, delay: 0.07)
                ForEach(0..<2, id: \.self) { t in
                    Text((t == 0 ? "Old Testament" : "New Testament").uppercased())
                        .font(.system(size: 12, weight: .bold)).tracking(1.2)
                        .foregroundStyle(c.subtext)
                        .padding(.top, 16).padding(.bottom, 8).padding(.leading, 4)
                    ForEach(t == 0 ? Array(0..<Bible.oldTestamentCount) : Array(Bible.oldTestamentCount..<Bible.names.count), id: \.self) { b in
                        let k = b, r = per[b].read, all = per[b].all, p = Tracker.percent(r, all)
                        let delay = 0.11 + Double(min(k, 14)) * 0.022
                        Card(radius: 16) {
                            VStack(alignment: .leading, spacing: 9) {
                                HStack {
                                    Text(Bible.names[b]).font(.system(size: 15, weight: .bold)).foregroundStyle(c.text)
                                    Spacer()
                                    Text(p).font(.system(size: 14, weight: r > 0 ? .bold : .regular))
                                        .foregroundStyle(r > 0 ? c.text : c.subtext)
                                }
                                MeterBar(share: all > 0 ? Double(r) / Double(all) : 0, height: 6, delay: k < 15 ? delay + 0.08 : 0)
                            }
                            .padding(.horizontal, 16).padding(.top, 12).padding(.bottom, 13)
                        }
                        .padding(.vertical, 4)
                        .popIn(shown || k >= 15, delay: delay)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("\(Bible.names[b]): \(p) read")
                    }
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
