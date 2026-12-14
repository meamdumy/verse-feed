import SwiftUI
import UniformTypeIdentifiers

/// Settings, a screen of its own: a list of what can be changed, each with a page of its own.
struct SettingsScreen: View {
    @EnvironmentObject var app: AppState
    let page: String

    var body: some View {
        let c = app.ui
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                BrowseHeader(title: SettingsScreen.title(page), subtitle: nil, showBack: true)
                    .padding(.bottom, 2)
                switch page {
                case "translation": TranslationPage()
                case "look": ThemePage()
                case "text": TextPage()
                case "reminder": ReminderPage()
                case "shuffle": ShufflePage()
                case "progress": ProgressPage()
                default: mainList
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, BottomBar.contentInset + 16)
            .foregroundStyle(c.text)
        }
        .scrollIndicators(.hidden)
        .accessibilityIdentifier("SettingsScreen")
    }

    static func title(_ page: String) -> String {
        ["translation": "Translation", "look": "Theme", "text": "Text", "reminder": "Daily notification",
         "shuffle": "Shuffle", "progress": "Reading progress"][page] ?? "Settings"
    }

    @ViewBuilder private var mainList: some View {
        let font = Fonts.imported.first { $0.id == (UserDefaults.standard.string(forKey: Fonts.fontKey) ?? "") }
        let size = UserDefaults.standard.object(forKey: Fonts.scaleKey) == nil ? 100 : UserDefaults.standard.integer(forKey: Fonts.scaleKey)
        Group {
            row("Translation", app.bible?.translation.title ?? "", "translation", 0)
            row("Theme", app.theme.label, "look", 1)
            row("Text", "\(size)% \u{00B7} \(font?.name ?? "Default font") \u{00B7} \(Fonts.lines) lines a verse", "text", 2)
            row("Daily notification", app.reminder.on ? "Each day at \(SettingsScreen.timeText(Reminder.time))" : "Off", "reminder", 3)
            row("Shuffle", app.algorithmOn ? "Learns from the verses you save" : "Random verses", "shuffle", 4)
            row("Reading progress", progressText, "progress", 5)
            SettingsRow(title: "Replay the tour", subtitle: "A quick look at how to get around") {
                app.go(.home, from: .leading)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) { app.showTour() }
            }
            .appearIn(0.07 + 6 * 0.04)
        }
    }

    private var progressText: String {
        guard let b = app.bible else { return "" }
        let n = app.tracker.total(b)
        return "\(Tracker.verses(n)) read \u{00B7} \(Tracker.percent(n, b.count)) of the Bible"
    }

    private func row(_ title: String, _ subtitle: String, _ to: String, _ k: Int) -> some View {
        SettingsRow(title: title, subtitle: subtitle) { app.go(.settings(to), from: .trailing) }
            .appearIn(0.07 + Double(k) * 0.04)
    }

    static func timeText(_ minutes: Int) -> String {
        var d = DateComponents()
        d.hour = minutes / 60
        d.minute = minutes % 60
        let date = Calendar.current.date(from: d) ?? Date()
        return date.formatted(date: .omitted, time: .shortened)
    }
}

struct SettingsRow: View {
    @EnvironmentObject var app: AppState
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        let c = app.ui
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(size: 17, weight: .bold)).foregroundStyle(c.text)
                Text(subtitle).font(.app(size: 14)).foregroundStyle(c.subtext).multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 18).padding(.vertical, 15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(c.surface))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(c.stroke, lineWidth: 1))
        }
        .buttonStyle(BounceStyle())
        .accessibilityLabel(title)
        .accessibilityValue(subtitle)
        .accessibilityIdentifier("Settings " + title)
    }
}

/// A section's small capitals heading.
struct SettingLabel: View {
    @EnvironmentObject var app: AppState
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.app(size: 12, weight: .bold)).tracking(1.2)
            .foregroundStyle(app.ui.subtext)
            .padding(.top, 10).padding(.bottom, 2).padding(.leading, 4)
    }
}

private struct Note: View {
    @EnvironmentObject var app: AppState
    let text: String

    var body: some View {
        Text(text).font(.app(size: 13)).foregroundStyle(app.ui.subtext)
            .padding(.horizontal, 4)
            .transaction { $0.animation = nil } // changes in place, no ghosting
    }
}

private struct TranslationPage: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SettingLabel(text: "Translation")
            Segmented(options: Translation.allCases.map(\.abbr), selected: app.translation.rawValue) {
                app.setTranslation(Translation(rawValue: $0) ?? .web)
            }
            Note(text: app.translationStatus)
        }
        .appearIn(0.07)
    }
}

/// A slider with its value beside its name.
struct SettingSlider: View {
    @EnvironmentObject var app: AppState
    let title: String
    let key: String
    let range: ClosedRange<Double>
    let step: Double
    let def: Double
    let format: (Int) -> String
    var onChange: (Int) -> Void = { _ in }
    var onDone: (Int) -> Void = { _ in }
    @State private var value: Double = 0
    @State private var loaded = false

    var body: some View {
        let c = app.ui
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.app(size: 15)).foregroundStyle(c.text)
                Spacer()
                Text(format(Int(value))).font(.app(size: 13, weight: .bold)).foregroundStyle(c.subtext).monospacedDigit()
            }
            Slider(value: $value, in: range, step: step, onEditingChanged: { editing in
                if !editing { onDone(Int(value)) }
            })
            .tint(Accent.b)
            .accessibilityLabel(title)
            .accessibilityValue(format(Int(value)))
        }
        .padding(.horizontal, 4)
        .onAppear {
            guard !loaded else { return }
            loaded = true
            let d = UserDefaults.standard
            value = d.object(forKey: key) == nil ? def : min(range.upperBound, max(range.lowerBound, Double(d.integer(forKey: key))))
        }
        .onChange(of: value) { _, v in
            guard loaded else { return }
            UserDefaults.standard.set(Int(v), forKey: key)
            onChange(Int(v))
        }
    }
}

private struct ThemePage: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SettingLabel(text: "Theme")
            Segmented(options: ThemeStyle.allCases.map(\.label), selected: app.theme.rawValue) {
                app.setTheme(ThemeStyle(rawValue: $0) ?? .colorful)
            }
            // Made again for each theme: each has its own bubbles.
            BubbleControls(style: app.theme)
                .id(app.theme)
                .padding(.top, 6)
                .transition(.opacity)
        }
        .appearIn(0.07)
    }
}

/// The theme's bubbles: their colour, speed and number (and on Custom, the background's colour first).
private struct BubbleControls: View {
    @EnvironmentObject var app: AppState
    let style: ThemeStyle
    @State private var bg = RGB.hex(Custom.background).color
    @State private var bubbles: Color

    init(style: ThemeStyle) {
        self.style = style
        _bubbles = State(initialValue: RGB.hex(Custom.bubbles(style)).color)
    }

    var body: some View {
        let c = app.ui
        VStack(alignment: .leading, spacing: 10) {
            if style == .custom {
                ColorPicker(selection: $bg, supportsOpacity: false) {
                    Text("Background").font(.app(size: 15)).foregroundStyle(c.text)
                }
                .accessibilityIdentifier("CustomBackground")
            }
            ColorPicker(selection: $bubbles, supportsOpacity: false) {
                Text("Bubbles").font(.app(size: 15)).foregroundStyle(c.text)
            }
            .accessibilityIdentifier("CustomBubbles")
            SettingSlider(title: "Bubble speed", key: Custom.key("bubble_speed", style), range: 0...300, step: 10, def: 100,
                          format: { $0 == 0 ? "Still" : "\(Double($0) / 100)".replacingOccurrences(of: ".0", with: "") + "\u{00D7}" },
                          onChange: { _ in app.backdrop.customChanged() })
            SettingSlider(title: "Bubble amount", key: Custom.key("bubble_amount", style), range: 0...40, step: 1, def: 14,
                          format: { $0 == 0 ? "None" : "\($0)" },
                          onChange: { _ in app.backdrop.customChanged() })
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(c.track))
        .onChange(of: bg) { _, v in
            let was = ThemeStyle.custom.isLight
            UserDefaults.standard.set(Int(Custom.hex(v)), forKey: "custom_bg")
            app.backdrop.customChanged()
            // Pale enough now (or no longer) for dark words: the whole app changes its colours.
            if ThemeStyle.custom.isLight != was { app.restyle() }
        }
        .onChange(of: bubbles) { _, v in
            UserDefaults.standard.set(Int(Custom.hex(v)), forKey: Custom.key("bubble_color", style))
            app.backdrop.customChanged()
        }
    }
}

/// Chips in rows, wrapping to the next row when one is full. With `hug` it is only as wide as its
/// widest row (as an HStack would be), rather than as wide as it may be.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var centered = false
    var hug = false

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 360
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, widest: CGFloat = 0
        for s in subviews {
            let z = s.sizeThatFits(.init(width: width, height: nil))
            if x > 0 && x + z.width > width {
                x = 0
                y += row + spacing
                row = 0
            }
            x += z.width + spacing
            row = max(row, z.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: hug ? min(width, widest) : width, height: y + row)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var rows: [[(LayoutSubview, CGSize)]] = [[]]
        var x: CGFloat = 0
        for s in subviews {
            let z = s.sizeThatFits(.init(width: bounds.width, height: nil))
            if x > 0 && x + z.width > bounds.width {
                rows.append([])
                x = 0
            }
            rows[rows.count - 1].append((s, z))
            x += z.width + spacing
        }
        var y = bounds.minY
        for r in rows {
            let used = r.reduce(0) { $0 + $1.1.width } + spacing * CGFloat(max(0, r.count - 1))
            var px = bounds.minX + (centered ? (bounds.width - used) / 2 : 0)
            let h = r.map(\.1.height).max() ?? 0
            for (s, z) in r {
                s.place(at: CGPoint(x: px, y: y + (h - z.height) / 2), proposal: .init(z))
                px += z.width + spacing
            }
            y += h + spacing
        }
    }
}

/// A choice in a row of chips; filled in when it's on.
struct Chip: View {
    @EnvironmentObject var app: AppState
    let label: String
    let on: Bool
    var font: Font? = nil
    let action: () -> Void

    var body: some View {
        let c = app.ui
        Button(action: action) {
            Text(label)
                .font(font ?? .app(size: 14, weight: .bold))
                .lineLimit(1)
                .foregroundStyle(on ? Color.white : c.text)
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background {
                    if on { Capsule().fill(Accent.gradient) } else { Capsule().fill(c.track) }
                }
        }
        .buttonStyle(BounceStyle())
        .accessibilityLabel(label)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

private struct TextPage: View {
    @EnvironmentObject var app: AppState
    @State private var importing = false
    @State private var fonts = Fonts.imported

    var body: some View {
        let chosen = UserDefaults.standard.string(forKey: Fonts.fontKey) ?? ""
        VStack(alignment: .leading, spacing: 14) {
            SettingSlider(title: "Size", key: Fonts.scaleKey, range: 80...150, step: 5, def: 100,
                          format: { "\($0)%" }, onDone: { _ in app.textChanged() })
                .accessibilityIdentifier("TextSize")
            SettingSlider(title: "Lines a verse page shows", key: Fonts.linesKey, range: 3...12, step: 1, def: 6,
                          format: { "\($0)" }, onDone: { _ in app.textChanged() })
            SettingLabel(text: "Font")
            FlowLayout {
                Chip(label: "Default", on: chosen.isEmpty) { choose("") }
                ForEach(fonts, id: \.id) { f in
                    Chip(label: f.name, on: chosen == f.id, font: Fonts.register(f.id).map { Font.custom($0, fixedSize: 14 * Fonts.scale) }) {
                        choose(f.id)
                    }
                    .contextMenu {
                        Button(role: .destructive) {
                            Fonts.remove(f)
                            fonts = Fonts.imported
                            app.say(f.name + " removed")
                            app.textChanged()
                        } label: { Label("Remove " + f.name, systemImage: "trash") }
                    }
                }
                Chip(label: "+ Import font", on: false) { importing = true }
            }
            if !fonts.isEmpty { Note(text: "Hold a font to remove it") }
        }
        .padding(.top, 8)
        .appearIn(0.07)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.font, UTType(filenameExtension: "ttf") ?? .font,
                                                                     UTType(filenameExtension: "otf") ?? .font]) { r in
            guard case .success(let url) = r else { return }
            if let name = Fonts.importFont(from: url) {
                fonts = Fonts.imported
                app.say(name + " imported")
                app.textChanged()
            } else {
                app.say("That file isn\u{2019}t a font this phone can use")
            }
        }
    }

    private func choose(_ id: String) {
        guard id != (UserDefaults.standard.string(forKey: Fonts.fontKey) ?? "") else { return }
        UserDefaults.standard.set(id, forKey: Fonts.fontKey)
        app.textChanged()
    }
}

private struct ReminderPage: View {
    @EnvironmentObject var app: AppState
    @State private var on = UserDefaults.standard.integer(forKey: Reminder.key) != 0
    @State private var time = Date()

    var body: some View {
        let c = app.ui
        VStack(alignment: .leading, spacing: 8) {
            SettingLabel(text: "Daily notification")
            Segmented(options: ["On", "Off"], selected: on ? 0 : 1) { i in
                let want = i == 0
                on = want
                guard let b = app.bible else { return }
                app.reminder.set(want, b) { ok in
                    on = ok
                    if want && !ok { app.say("Allow notifications for Verse Feed to get the daily reminder") }
                }
            }
            Note(text: on ? "The verse of the day, each day at \(SettingsScreen.timeText(Reminder.time))" : "Get the verse of the day as a notification")
            HStack {
                Text("Time").font(.app(size: 15)).foregroundStyle(c.text)
                Spacer()
                DatePicker("Time", selection: $time, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .accessibilityIdentifier("ReminderTime")
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(c.track))
            .padding(.top, 4)
        }
        .appearIn(0.07)
        .onAppear {
            var d = DateComponents()
            d.hour = Reminder.time / 60
            d.minute = Reminder.time % 60
            time = Calendar.current.date(from: d) ?? Date()
        }
        .onChange(of: time) { _, t in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: t)
            let m = (parts.hour ?? 8) * 60 + (parts.minute ?? 0)
            guard m != Reminder.time else { return }
            Reminder.time = m
            if let b = app.bible { app.reminder.schedule(b) }
        }
    }
}

private struct ShufflePage: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SettingLabel(text: "Shuffle algorithm")
            Segmented(options: ["On", "Off"], selected: app.algorithmOn ? 0 : 1) { app.setAlgorithm($0 == 0) }
            Note(text: app.algorithmState)
            ClearButton(label: "Clear algorithm") { app.clearAlgorithm() }
                .padding(.top, 2)
        }
        .appearIn(0.07)
    }
}

private struct ProgressPage: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SettingLabel(text: "Reading progress")
            ProgressLine(tracker: app.tracker)
            ClearButton(label: "Clear progress") { app.tracker.clearReading() }
                .padding(.top, 2)
        }
        .appearIn(0.07)
    }
}

/// Pops in shortly after the screen slides in (the delay staggers a list).
private struct AppearIn: ViewModifier {
    let delay: Double
    @State private var shown = false

    func body(content: Content) -> some View {
        content.popIn(shown, delay: delay).onAppear { shown = true }
    }
}

extension View {
    func appearIn(_ delay: Double) -> some View { modifier(AppearIn(delay: delay)) }
}
