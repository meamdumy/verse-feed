import SwiftUI

/// One step of the tour: what it points at (nil: nothing, the screen dims), what it says, and the swipe
/// a finger shows ("up", "down", "side" or "hold").
struct TourStep {
    let target: String?
    let title: String
    let text: String
    let gesture: String?
}

/// A guided tour of Home: everything around it dims, a spotlight moves to each thing in turn (the tabs,
/// Topics, your saved verses and notes, Statistics, Settings) and a card beside it says how to use it.
/// Swipes are shown by a finger that slides across the screen. It opens the first time the app is
/// opened, and Settings can play it again. The same steps as on Android and the web.
enum Tour {
    static let steps: [TourStep] = [
        TourStep(target: nil, title: "Welcome to Verse Feed", text: "Here\u{2019}s a quick look at how to get around.", gesture: nil),
        TourStep(target: "tab1", title: "Read", text: "Tap Read to read the Bible from Genesis on. Swipe up for the next verse, and down to go back.", gesture: "up"),
        TourStep(target: nil, title: "Hold a verse", text: "Hold any verse to open its footnotes and study notes, and hold again to close them. The compare button shows it in both translations.", gesture: "hold"),
        TourStep(target: "tab2", title: "Shuffle", text: "An endless feed of verses that learns from the ones you save.", gesture: nil),
        TourStep(target: "tab3", title: "Search", text: "Search everything: verses, your notes and saved verses, topics and who\u{2019}s speaking. The button beside the bar filters it.", gesture: nil),
        TourStep(target: nil, title: "Swipe down to search", text: "On Home, pull down from the top and the search drops in, wherever you are on the page.", gesture: "down"),
        TourStep(target: nil, title: "Swipe between tabs", text: "Swipe left or right anywhere to move from one tab to the next.", gesture: "side"),
        TourStep(target: "topics", title: "Topics", text: "Verses gathered by topic, starting with the ones you come back to most.", gesture: nil),
        TourStep(target: "pair", title: "Saved verses and notes", text: "Double-tap a verse to save it, or tap its pencil to write a note. Both have their own search.", gesture: nil),
        TourStep(target: "stats", title: "Statistics", text: "Tap here for your recap, favorite topics and how much of the Bible you\u{2019}ve read. The flame is your streak.", gesture: nil),
        TourStep(target: "gear", title: "Settings", text: "Your translation, a theme of your own colors, the text size and font, the daily notification, and this tour again.", gesture: nil),
    ]
}

/// Where the tour's targets are on screen (global coordinates), kept as they're laid out.
final class TourFrames {
    var frames: [String: CGRect] = [:]
}

private struct TourTarget: ViewModifier {
    @EnvironmentObject var app: AppState
    let key: String

    func body(content: Content) -> some View {
        content.onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { app.tourFrames.frames[key] = $0 }
    }
}

extension View {
    /// Marks a view the tour can point at.
    func tourTarget(_ key: String) -> some View { modifier(TourTarget(key: key)) }
}

extension AppState {
    /// The first time the app opens (not after an update, nor in automated runs): the tour.
    func maybeTour() {
        guard !defaults.bool(forKey: "tutorial_seen") else { return }
        let args = defaults.volatileDomain(forName: UserDefaults.argumentDomain)
        if (uiTest || args["startScreen"] != nil) && args["tour"] == nil { return }
        // Someone already using the app (from before there was a tutorial) doesn't need it.
        if tracker.firstDay < Tracker.today || likes.count > 0 || myNotes.count > 0 || readPos != nil {
            defaults.set(true, forKey: "tutorial_seen")
            return
        }
        showTour()
    }

    func showTour() {
        guard !tourOn, bible != nil else { return }
        if settingsOpen { closeSettings() }
        if screen != .home {
            go(.home, from: .leading)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) { self.showTour() }
            return
        }
        homeScrollToTop += 1
        tourLeaving = false
        tourOn = true
    }

    func closeTour() {
        guard tourOn, !tourLeaving else { return }
        defaults.set(true, forKey: "tutorial_seen")
        tourLeaving = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.24) {
            guard self.tourLeaving else { return }
            self.tourOn = false
            self.tourLeaving = false
        }
    }
}

struct TourOverlay: View {
    @EnvironmentObject var app: AppState
    @State private var step = 0
    @State private var hole: CGRect = .zero
    @State private var shown = false
    @State private var cardHeight: CGFloat = 150
    private var calm: Bool { UIAccessibility.isReduceMotionEnabled }
    private static let glide = Animation.timingCurve(0.2, 0, 0, 1, duration: 0.32)

    var body: some View {
        GeometryReader { g in
            let size = g.size, s = Tour.steps[step]
            let width = min(420, size.width - 32)
            let top = cardTop(size)
            ZStack(alignment: .topLeading) {
                // The dimming, with the spotlight cut out of it.
                Rectangle().fill(Color.black.opacity(0.62))
                    .mask {
                        ZStack {
                            Rectangle()
                            RoundedRectangle(cornerRadius: hole == .zero ? 0 : 22, style: .continuous)
                                .frame(width: hole.width, height: hole.height)
                                .position(x: hole == .zero ? size.width / 2 : hole.midX, y: hole == .zero ? size.height / 2 : hole.midY)
                                .blendMode(.destinationOut)
                        }
                        .compositingGroup()
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {} // nothing underneath can be tapped during the tour

                if let gesture = s.gesture {
                    Finger(kind: gesture, calm: calm)
                        .position(x: size.width / 2, y: (hole == .zero ? size.height * 0.3 : min(hole.minY, size.height * 0.62)) - 70)
                        .allowsHitTesting(false)
                }

                card(width: width)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { cardHeight = $0 }
                    .position(x: size.width / 2, y: top + cardHeight / 2)
                    .scaleEffect(shown ? 1 : 0.9)
            }
        }
        .ignoresSafeArea()
        .opacity(shown && !app.tourLeaving ? 1 : 0)
        .animation(.easeIn(duration: 0.22), value: app.tourLeaving)
        .onAppear {
            place(animated: false)
            withAnimation(calm ? nil : .spring(response: 0.38, dampingFraction: 0.75)) { shown = true }
        }
    }

    /// Below the spotlight if it's in the top half, above it otherwise; in the middle when there's none.
    private func cardTop(_ size: CGSize) -> CGFloat {
        let gap: CGFloat = 14
        var top: CGFloat
        if hole == .zero { top = (size.height - cardHeight) / 2 }
        else if hole.midY < size.height / 2 { top = hole.maxY + gap }
        else { top = hole.minY - gap - cardHeight }
        return max(60, min(size.height - cardHeight - 24, top))
    }

    private func card(width: CGFloat) -> some View {
        let c = app.ui, s = Tour.steps[step], last = step == Tour.steps.count - 1
        return VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(s.title).font(.app(size: 20, weight: .bold)).foregroundStyle(c.text)
                Text(s.text).font(.app(size: 15)).foregroundStyle(c.subtext).fixedSize(horizontal: false, vertical: true)
            }
            .id(step)
            .transition(.opacity.combined(with: .offset(y: 4)))
            HStack(spacing: 6) {
                ForEach(0..<Tour.steps.count, id: \.self) { i in
                    Capsule().fill(i == step ? AnyShapeStyle(Accent.gradient) : AnyShapeStyle(c.text.opacity(0.25)))
                        .frame(width: i == step ? 18 : 6, height: 6)
                }
            }
            .padding(.top, 14)
            HStack {
                Button { app.closeTour() } label: {
                    Text("Skip").font(.app(size: 14, weight: .bold)).foregroundStyle(c.subtext)
                        .padding(.horizontal, 16).padding(.vertical, 9)
                }
                .buttonStyle(BounceStyle())
                .opacity(last ? 0 : 1)
                .disabled(last)
                .accessibilityLabel("Skip the tour")
                Spacer()
                Button { next() } label: {
                    Text(last ? "Done" : "Next").font(.app(size: 14, weight: .bold))
                        .foregroundStyle(app.theme.isLight ? Color.white : Color(red: 0.11, green: 0.114, blue: 0.141))
                        .padding(.horizontal, 16).padding(.vertical, 9)
                        .background(Capsule().fill(c.text))
                }
                .buttonStyle(BounceStyle())
            }
            .padding(.top, 16)
        }
        .padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 14)
        .frame(width: width, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(c.sheet))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(c.stroke, lineWidth: 1))
        .shadow(color: .black.opacity(0.25), radius: 24, y: 10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Tour, \(step + 1) of \(Tour.steps.count): \(s.title)")
        .accessibilityIdentifier("TourCard")
    }

    private func next() {
        guard step + 1 < Tour.steps.count else { app.closeTour(); return }
        let i = step + 1, target = Tour.steps[i].target
        // Home's rows may be below the fold: bring them into view first.
        var wait = 0.0
        if let t = target, t == "topics" || t == "pair" || t == "stats" || t == "gear" {
            let id = t == "topics" ? "tourTopics" : t == "pair" ? "tourPair" : "top"
            if app.tourScroll != id { app.tourScroll = id; wait = 0.35 }
        }
        withAnimation(calm ? nil : .easeOut(duration: 0.2)) { step = i }
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) { place(animated: true) }
    }

    private func place(animated: Bool) {
        let s = Tour.steps[step]
        var r = CGRect.zero
        if let t = s.target, let f = app.tourFrames.frames[t], f.width > 0 { r = f.insetBy(dx: -6, dy: -6) }
        withAnimation(animated && !calm ? TourOverlay.glide : nil) { hole = r }
    }
}

/// A fingertip sliding the way a swipe goes, over and over.
private struct Finger: View {
    let kind: String
    let calm: Bool

    var body: some View {
        TimelineView(.animation(paused: calm)) { ctx in
            let t = calm ? 0.5 : ctx.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.3) / 1.3
            let k = 0.5 - 0.5 * cos(.pi * t) // eased
            let vertical = kind == "up" || kind == "down"
            let travel: CGFloat = vertical ? 60 : 90
            let d = (travel - 2 * travel * k) * (kind == "down" ? -1 : 1)
            let fade = t < 0.2 ? t / 0.2 : t > 0.75 ? (1 - t) / 0.25 : 1
            // A press that stays down: it sinks in, holds, and lets go.
            let press: CGFloat = t < 0.2 ? 1.25 - 0.25 * t / 0.2 : t < 0.7 ? 1 - 0.14 * (t - 0.2) / 0.5 : 0.86 + 0.34 * (t - 0.7) / 0.3
            Circle().fill(Color.white.opacity(0.9))
                .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 8))
                .frame(width: 44, height: 44)
                .shadow(color: .black.opacity(0.3), radius: 8, y: 4)
                .scaleEffect(kind == "hold" && !calm ? press : 1)
                .offset(x: kind == "hold" || vertical ? 0 : d, y: kind == "hold" ? 0 : vertical ? d : 0)
                .opacity(calm ? 1 : fade)
        }
        .frame(width: 44, height: 44)
    }
}
