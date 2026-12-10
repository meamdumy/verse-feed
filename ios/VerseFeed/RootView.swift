import SwiftUI

@main
struct VerseFeedApp: App {
    @StateObject private var app = AppState()

    init() {
        NoteDates.warm()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                // A new day for the streak, even if the app stayed open.
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    app.tracker.markToday()
                    app.tracker.enter()
                }
                // The time just spent goes into the day's total.
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willResignActiveNotification)) { _ in
                    app.tracker.exit()
                    app.topicViews.flush()
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var app: AppState
    @State private var warming = true // see NoteWarmup

    var body: some View {
        ZStack {
            BackgroundView(backdrop: app.backdrop, style: app.theme)

            if warming {
                NoteWarmup()
                    .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { warming = false } }
            }

            if let bible = app.bible {
                ScreensView(app: app, bible: bible, current: app.screenID, beside: app.beside?.id)
                    .ignoresSafeArea()

                StatusFade(app: app, light: app.theme.isLight, shown: !app.screen.isFeed)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                // The feed's verse counter sits outside the sliding screens, so it stays put when
                // you switch between Read, Shuffle and today's verse.
                CounterLayer(bible: bible)
                    .zIndex(0.5) // also while it slides away
            } else {
                ProgressView().tint(app.ui.text)
            }

            VStack {
                Spacer()
                BottomBar()
            }
            .ignoresSafeArea(.keyboard)

            if let s = app.toast {
                VStack {
                    Spacer()
                    Text(s)
                        .font(.system(size: 14)).foregroundStyle(app.ui.text)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 18).padding(.vertical, 11)
                        .background(Capsule().fill(.regularMaterial))
                        .overlay(Capsule().stroke(app.ui.stroke, lineWidth: 1))
                        .padding(.horizontal, 24)
                        .padding(.bottom, BottomBar.contentInset + 16)
                }
                .transition(.opacity)
                .allowsHitTesting(false)
                .zIndex(1)
            }

            if app.settingsShown {
                SettingsOverlay()
                    .zIndex(2)
            }

            if app.tourOn {
                TourOverlay()
                    .zIndex(2)
            }

            if let e = app.noteEditing {
                NoteOverlay(editing: e, text: app.myNotes.text(e.id))
                    .id(e.id)
                    .zIndex(2)
            }

            if app.uiTest { // test runs only: lines the recorded video up with the test's steps
                Button("SyncFlash") { app.flashForSync() }
                    .frame(width: 44, height: 44)
                    .opacity(0.02)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(.top, 120)
                    .zIndex(3)
                #if DEBUG
                if let b = app.bible {
                    VStack { Text("selftest " + Likes.selfTest(b)); Text("algorithm " + app.algorithmTest) }.font(.system(size: 6)).opacity(0.02)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                        .allowsHitTesting(false)
                        .zIndex(3)
                }
                #endif
                if app.syncFlash {
                    Color(red: 1, green: 0, blue: 1).ignoresSafeArea().zIndex(4)
                }
            }
        }
        .background(SwipeCatcher(app: app))
        // Only the note card uses the keyboard, and it stays where it is: nothing here makes room for it
        // (which would lay everything out again on each frame of the keyboard sliding up).
        .ignoresSafeArea(.keyboard)
        .preferredColorScheme(app.theme.isLight ? .light : .dark)
    }
}

extension AnyTransition {
    /// Like pages on a strip: the new screen slides fully in from `edge` while the old one slides fully
    /// out the other side, in step. (SwiftUI's own push also fades both, leaving the screen empty
    /// for a moment halfway.)
    static func strip(from edge: Edge) -> AnyTransition {
        let size = UIScreen.main.bounds.size
        let x: CGFloat = edge == .trailing ? size.width : edge == .leading ? -size.width : 0
        let y: CGFloat = edge == .bottom ? size.height : edge == .top ? -size.height : 0
        return .asymmetric(insertion: .offset(x: x, y: y), removal: .offset(x: -x, y: -y))
    }
}

/// The universal bottom bar (TikTok-style): Home, Read, Shuffle, Go to. A glowing indicator glides
/// to the active tab and its icon pops.
struct BottomBar: View {
    @EnvironmentObject var app: AppState

    /// Height the bar takes above the home indicator; screens keep their content clear of it.
    static let contentInset: CGFloat = 70
    /// Its own height, from its padding and icons.
    static let height: CGFloat = 4 + 4 + 9 + 36 + 10

    private let icons = ["house.fill", "book.closed.fill", "shuffle", "magnifyingglass"]
    private let names = ["Home", "Read", "Shuffle", "Go to"]

    var body: some View {
        let active = app.screen.tab
        let c = app.ui
        let light = app.theme.isLight
        HStack(spacing: 0) {
            ForEach(0..<4, id: \.self) { i in
                Button { app.selectTab(i) } label: {
                    VStack(spacing: 0) {
                        Color.clear.frame(width: 32, height: 4)
                            .padding(.bottom, 9)
                        Image(systemName: icons[i])
                            .font(.system(size: 30, weight: .semibold))
                            .foregroundStyle(i == active ? c.text : c.subtext)
                            .scaleEffect(i == active ? 1 : 0.9)
                            .frame(height: 36)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
                    .padding(.bottom, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(BounceStyle())
                .accessibilityLabel(names[i])
                .accessibilityAddTraits(i == active ? .isSelected : [])
                .tourTarget("tab\(i)")
            }
        }
        .overlay(alignment: .top) {
            TabIndicator(app: app, active: active)
                .frame(height: 4)
                .padding(.top, 4)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.62), value: active)
        .background {
            // Frosted glass: blurs whatever passes behind it, under a light tint.
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(light ? Color.white.opacity(0.3) : Color.black.opacity(0.3))
                .overlay(alignment: .top) { Rectangle().fill(c.stroke).frame(height: 0.5) }
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

/// The settings card. It grows out of the gear (top right of Home) while the screen dims.
struct SettingsOverlay: View {
    @EnvironmentObject var app: AppState
    @State private var shown = false
    @State private var reminderOn = UserDefaults.standard.integer(forKey: Reminder.key) != 0

    var body: some View {
        let c = app.ui
        ZStack(alignment: .top) {
            Color.black.opacity(shown ? 0.4 : 0)
                .ignoresSafeArea()
                .onTapGesture { app.closeSettings() }

            FitOrScroll(maxHeight: UIScreen.main.bounds.height - 300) { // clear of the bottom bar
            VStack(alignment: .leading, spacing: 0) {
                Text("Settings").font(.system(size: 20, weight: .bold)).foregroundStyle(c.text)
                    .popIn(shown, delay: 0.06)

                VStack(alignment: .leading, spacing: 0) {
                    label("Translation")
                    Segmented(options: Translation.allCases.map(\.abbr),
                              selected: app.translation.rawValue) { app.setTranslation(Translation(rawValue: $0) ?? .web) }
                    Text(app.translationStatus)
                        .font(.system(size: 13)).foregroundStyle(c.subtext)
                        .padding(.top, 8).padding(.leading, 4)
                        .transaction { $0.animation = nil } // changes in place, no ghosting
                }
                .popIn(shown, delay: 0.10)

                VStack(alignment: .leading, spacing: 0) {
                    label("Theme")
                    Segmented(options: ThemeStyle.allCases.map(\.label),
                              selected: app.theme.rawValue) { app.setTheme(ThemeStyle(rawValue: $0) ?? .colorful) }
                }
                .popIn(shown, delay: 0.145)

                VStack(alignment: .leading, spacing: 0) {
                    label("Shuffle algorithm")
                    Segmented(options: ["On", "Off"], selected: app.algorithmOn ? 0 : 1) { app.setAlgorithm($0 == 0) }
                    Text(app.algorithmState)
                        .font(.system(size: 13)).foregroundStyle(c.subtext)
                        .padding(.top, 8).padding(.leading, 4)
                        .transaction { $0.animation = nil } // changes in place, no ghosting
                    ClearButton(label: "Clear algorithm") { app.clearAlgorithm() }
                        .padding(.top, 10)
                }
                .popIn(shown, delay: 0.19)

                VStack(alignment: .leading, spacing: 0) {
                    label("Reading progress")
                    ProgressLine(tracker: app.tracker)
                    ClearButton(label: "Clear progress") { app.tracker.clearReading() }
                        .padding(.top, 10)
                }
                .popIn(shown, delay: 0.235)

                // A notification with the verse of the day each morning (off until turned on).
                VStack(alignment: .leading, spacing: 0) {
                    label("Daily reminder")
                    Segmented(options: ["On", "Off"], selected: reminderOn ? 0 : 1) { i in
                        let on = i == 0
                        reminderOn = on
                        guard let b = app.bible else { return }
                        app.reminder.set(on, b) { ok in
                            reminderOn = ok
                            if on && !ok { app.say("Allow notifications for Verse Feed to get the daily reminder") }
                        }
                    }
                    Text(reminderOn ? "The verse of the day, each morning" : "Get the verse of the day as a notification")
                        .font(.system(size: 13)).foregroundStyle(c.subtext)
                        .padding(.horizontal, 4).padding(.top, 8)
                }
                .popIn(shown, delay: 0.28)

                // The tour of Home that opens the first time, again.
                VStack(alignment: .leading, spacing: 0) {
                    label("Help")
                    Button {
                        app.closeSettings()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { app.showTour() }
                    } label: {
                        Text("Replay tutorial")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(c.text)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(c.track))
                    }
                    .buttonStyle(BounceStyle())
                }
                .popIn(shown, delay: 0.325)
            }
            .padding(.horizontal, 18).padding(.top, 16).padding(.bottom, 20)
            }
            .frame(width: min(360, UIScreen.main.bounds.width - 32))
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(c.sheet))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(c.stroke, lineWidth: 1))
            .shadow(color: .black.opacity(0.25), radius: 24, y: 10)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("SettingsCard")
            .padding(.top, 90) // below the title and the gear
            // Grows out of the gear and shrinks back into it. The overlay stays on screen while it
            // does: SwiftUI animates only a removed view's own transition, not those inside it.
            .scaleEffect(shown ? 1 : 0.55, anchor: UnitPoint(x: 0.92, y: 0))
            .opacity(shown ? 1 : 0)
        }
        .onAppear { withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) { shown = true } }
        .onChange(of: app.settingsOpen) { _, open in
            withAnimation(open ? .spring(response: 0.34, dampingFraction: 0.78) : .easeIn(duration: 0.18)) { shown = open }
        }
    }

    private func label(_ s: String) -> some View {
        Text(s.uppercased())
            .font(.system(size: 12, weight: .bold)).tracking(1.2)
            .foregroundStyle(app.ui.subtext)
            .padding(.top, 18).padding(.bottom, 8).padding(.leading, 4)
    }
}

/// Its content in a scroll view as tall as the content, up to maxHeight (past that, it scrolls). One copy
/// of the content, so what's in it keeps its state.
struct FitOrScroll<Content: View>: View {
    let maxHeight: CGFloat
    @ViewBuilder let content: () -> Content
    @State private var height: CGFloat = 0

    var body: some View {
        ScrollView(showsIndicators: false) {
            content()
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: height > 0 ? min(height, maxHeight) : nil)
    }
}

/// "Clear algorithm" and "Clear progress". So nothing is cleared by accident: tap it, slide the knob all
/// the way right, then all the way back. Let go early and the knob goes back to where that slide began;
/// leave it alone for 5 seconds and it's a plain button again. With VoiceOver, a second activation
/// clears. The saved verses stay.
struct ClearButton: View {
    @EnvironmentObject var app: AppState
    let label: String
    let clear: () -> Void

    private enum Phase { case idle, right, back, done }
    @State private var phase = Phase.idle
    @State private var title: String?
    @State private var p: CGFloat = 0 // where the knob is: 0 left, 1 right
    @State private var knob: CGFloat = 0 // how much of the knob shows
    @State private var from: CGFloat? // where the knob was when this slide began
    @State private var width: CGFloat = 300
    @State private var waits = 0
    private static let warn = Color(red: 0xE5 / 255, green: 0x48 / 255, blue: 0x4D / 255)
    private let inset: CGFloat = 4, height: CGFloat = 46
    private var armed: Bool { phase == .right || phase == .back }
    private var calm: Bool { UIAccessibility.isReduceMotionEnabled }
    private var travel: CGFloat { max(1, width - 2 * inset - (height - 2 * inset)) }

    var body: some View {
        let s: CGFloat = height - 2 * inset
        let x: CGFloat = inset + p * travel
        let back = phase == .back
        let room: CGFloat = (s + inset) * min(1, knob)
        let shift: CGFloat = room / 2 * (1 - 2 * p) // the words sit in the room the knob leaves
        let under: CGFloat = back ? 1 - p : p
        let wordsAlpha: Double = knob > 0.001 ? Double(1 - 0.55 * under) : 1
        let knobAlpha: Double = Double(min(1, knob * 2))
        let trailAlpha: Double = Double(min(1, knob))
        let words: String = title ?? label
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 15, style: .continuous).fill(app.ui.track)
            // The trail behind the knob, warmer once it's on its way back to clear.
            Capsule()
                .fill((back ? ClearButton.warn : Accent.b).opacity(0.25))
                .frame(width: max(0, x + s - inset), height: s)
                .offset(x: inset)
                .opacity(trailAlpha)
            Text(words)
                .font(Font.system(size: 14, weight: .bold))
                .foregroundStyle(app.ui.text)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .id(words)
                .transition(.opacity)
                .opacity(wordsAlpha)
                .offset(x: shift)
            Circle()
                .fill(LinearGradient(colors: [Accent.a, back ? ClearButton.warn.opacity(0.9) : Accent.b],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(
                    Image(systemName: "chevron.right")
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(back ? 180 : 0)))
                .frame(width: s, height: s)
                .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
                .scaleEffect(knob)
                .opacity(knobAlpha)
                .offset(x: x)
        }
        .frame(height: height)
        .background(GeometryReader { g in
            Color.clear
                .onAppear { width = g.size.width }
                .onChange(of: g.size.width) { _, w in width = w }
        })
        .contentShape(Rectangle())
        .onTapGesture { armed ? nudge() : press() }
        .gesture(DragGesture(minimumDistance: 6)
            .onChanged { v in
                guard armed else { return }
                waits += 1 // not left alone
                let start = from ?? p
                from = start
                p = min(1, max(0, start + v.translation.width / travel))
                if phase == .right && p >= 1 {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(calm ? nil : .easeOut(duration: 0.22)) { phase = .back }
                    say("\u{2190}  Slide back to clear")
                } else if phase == .back && p <= 0 {
                    done()
                }
            }
            .onEnded { _ in
                from = nil
                guard armed else { return }
                withAnimation(calm ? nil : .spring(response: 0.3, dampingFraction: 0.72)) { p = phase == .back ? 1 : 0 }
                wait()
            }, including: armed ? .all : .subviews)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title ?? label)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { armed ? done() : press() }
    }

    /// Tapped: the knob pops in on the left and the button says what to do.
    private func press() {
        phase = .right
        p = 0
        say(UIAccessibility.isVoiceOverRunning ? "Tap again to clear" : "Slide right  \u{2192}")
        withAnimation(calm ? nil : .spring(response: 0.3, dampingFraction: 0.6)) { knob = 1 }
        wait()
    }

    private func done() {
        phase = .done
        clear()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        say("Cleared  \u{2713}")
        withAnimation(calm ? nil : .easeOut(duration: 0.2)) { knob = 0 }
        waits += 1
        let w = waits
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { if w == waits { toIdle() } }
    }

    private func toIdle() {
        phase = .idle
        say(nil)
        withAnimation(calm ? nil : .easeOut(duration: 0.22)) { knob = 0; p = 0 }
    }

    /// Back to a plain button after 5 seconds left alone.
    private func wait() {
        waits += 1
        let w = waits
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { if w == waits && armed { toIdle() } }
    }

    /// A tap on the armed slider: the knob hops right a little and back, to show it slides.
    private func nudge() {
        wait()
        guard !calm, phase == .right else { return }
        withAnimation(.easeOut(duration: 0.16)) { p = 0.14 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            if phase == .right && from == nil {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { p = 0 }
            }
        }
    }

    /// New words: the old ones fade out as the new ones fade in.
    private func say(_ s: String?) {
        withAnimation(calm ? nil : .easeInOut(duration: 0.18)) { title = s }
        if let s { UIAccessibility.post(notification: .announcement, argument: s) }
    }
}

/// Equal-width options on a track, with a gradient highlight that glides to the option you tap.
struct Segmented: View {
    @EnvironmentObject var app: AppState
    let options: [String]
    let selected: Int
    let onSelect: (Int) -> Void
    @Namespace private var ns

    var body: some View {
        let c = app.ui
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { i, title in
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { onSelect(i) }
                } label: {
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(i == selected ? Color.white : c.text)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background {
                            if i == selected {
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .fill(Accent.gradient)
                                    .matchedGeometryEffect(id: "highlight", in: ns)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(BounceStyle())
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(c.track))
    }
}

/// The note card's parts, drawn once unseen while the app starts: the first text editor an app shows sets
/// up the text system and loads the serif font, and the first frosted glass sets up its blur, which made
/// the card late the first time its pencil was tapped. Nothing is focused, so no keyboard is involved.
private struct NoteWarmup: View {
    @State private var text = "Warm"

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.ultraThinMaterial)
            TextEditor(text: $text)
                .font(.system(size: 17, design: .serif))
                .scrollContentBackground(.hidden)
        }
        .frame(width: 60, height: 40)
        .opacity(0.001)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
