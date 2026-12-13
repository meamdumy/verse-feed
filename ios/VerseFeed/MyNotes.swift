import SwiftUI

/// What you've written about verses, keyed by the same verse ids as likes (book, chapter and verse), so a
/// note stays with its verse in every translation. Stored as JSON, as on Android and the web:
/// {"id": {"t": text, "at": millis}}.
final class MyNotes {
    /// Posted (object: the verse id) whenever a note's card closes, saved or not.
    static let closed = Notification.Name("VerseFeedNoteClosed")
    private static let key = "my_notes"
    private let defaults: UserDefaults
    private var notes: [String: [String: Any]] = [:]

    init(defaults: UserDefaults) {
        self.defaults = defaults
        if let s = defaults.string(forKey: MyNotes.key), let d = s.data(using: .utf8),
           let o = try? JSONSerialization.jsonObject(with: d) as? [String: [String: Any]] {
            notes = o
        } else if let b = defaults.string(forKey: "my_notes_b64"), let d = Data(base64Encoded: b), // UI tests only
                  let o = try? JSONSerialization.jsonObject(with: d) as? [String: [String: Any]] {
            notes = o
        }
    }

    func text(_ id: Int) -> String { notes[String(id)]?["t"] as? String ?? "" }

    func has(_ id: Int) -> Bool { !text(id).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// A note: its verse, when it was written, and what it says.
    struct Note {
        let id: Int
        let at: Int64
        let text: String
    }

    /// Every note, the newest first.
    var all: [Note] {
        notes.compactMap { k, v -> Note? in
            guard let id = Int(k), let t = v["t"] as? String,
                  !t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            return Note(id: id, at: (v["at"] as? NSNumber)?.int64Value ?? 0, text: t)
        }
        .sorted { $0.at != $1.at ? $0.at > $1.at : $0.id < $1.id }
    }

    var count: Int { all.count }

    /// Your notes as a file, newest first. The same format on Android, iPhone and the web.
    func export() -> Data {
        let list: [[String: Any]] = all.map { n in
            ["ref": Likes.ref(n.id), "book": (n.id >> 16) + 1, "chapter": (n.id >> 8) & 0xFF, "verse": n.id & 0xFF,
             "text": n.text, "written": n.at]
        }
        let o: [String: Any] = ["app": "Verse Feed", "type": "notes", "version": 1, "notes": list]
        return (try? JSONSerialization.data(withJSONObject: o, options: [.prettyPrinted, .sortedKeys])) ?? Data()
    }

    /// Adds the notes in an exported file; a note you already have on a verse is kept as it is.
    /// (added, kept), or nil if this isn't a notes file.
    func importFile(_ data: Data, _ b: Bible, now: Int64) -> (added: Int, kept: Int)? {
        guard let o = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              o["type"] as? String == "notes", let list = o["notes"] as? [Any] else { return nil }
        var added = 0, kept = 0
        for item in list {
            guard let v = item as? [String: Any], var text = v["text"] as? String,
                  let n = v["book"] as? Int, let ch = v["chapter"] as? Int, let vs = v["verse"] as? Int else { continue }
            while let last = text.last, last.isWhitespace { text.removeLast() }
            if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { continue }
            let book = n - 1
            guard book >= 0, book < Bible.names.count, ch >= 1, ch <= b.chapterCount(book),
                  vs >= 1, vs <= Likes.lastVerse(b, book, ch) else { continue }
            let id = Likes.id(book, ch, vs)
            if has(id) { kept += 1; continue }
            let t = (v["written"] as? NSNumber)?.int64Value ?? 0
            notes[String(id)] = ["t": String(text.prefix(20_000)), "at": t > 0 && t <= now ? t : now]
            added += 1
        }
        if added > 0 { store() }
        return (added, kept)
    }

    private func store() {
        if let d = try? JSONSerialization.data(withJSONObject: notes), let s = String(data: d, encoding: .utf8) {
            defaults.set(s, forKey: MyNotes.key)
        }
    }

    /// Saves a note (an empty one removes it). Whether anything changed.
    @discardableResult
    func set(_ id: Int, _ text: String) -> Bool {
        var t = text
        while let last = t.last, last.isWhitespace { t.removeLast() }
        while let first = t.first, first.isNewline { t.removeFirst() }
        if t == self.text(id) { return false }
        if t.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            notes.removeValue(forKey: String(id))
        } else {
            notes[String(id)] = ["t": t, "at": Likes.now]
        }
        store()
        return true
    }
}

/// The note being written: which verse, and where its pencil is (the card grows out of it).
struct NoteEditing: Equatable {
    let id: Int
    let ref: String
    let from: CGRect
}

/// The pencil beside a verse's notes button; a dot shows there's a note.
struct NoteButton: View {
    let colors: FeedColors
    let light: Bool
    let on: Bool // its card is open
    let has: Bool
    let action: () -> Void

    var body: some View {
        let ink = on ? (light ? Color.white : Color(red: 0.114, green: 0.125, blue: 0.145)) : colors.text
        Button(action: action) {
            Image(systemName: "pencil")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(ink)
                .frame(width: 35, height: 35)
                .background(Circle().fill(on ? colors.text : colors.pill))
                .overlay(alignment: .topTrailing) {
                    Circle().fill(ink)
                        .frame(width: 7, height: 7)
                        .scaleEffect(has ? 1 : 0.001)
                        .padding(4)
                        .animation(UIAccessibility.isReduceMotionEnabled ? nil
                            : .spring(response: 0.3, dampingFraction: 0.55), value: has)
                }
                .animation(.easeOut(duration: 0.2), value: on)
        }
        .buttonStyle(BounceStyle())
        .accessibilityLabel(has ? "Your note (written)" : "Write a note")
    }
}

/// The card for writing your note. It grows out of the pencil while the screen dims, under the verse
/// counter where the keyboard never covers it.
struct NoteOverlay: View {
    @EnvironmentObject var app: AppState
    let editing: NoteEditing
    @State private var text: String
    @State private var shown = false
    @State private var had: Bool // whether there was a note when the card opened (Delete shows then)

    init(editing: NoteEditing, text: String) {
        self.editing = editing
        _text = State(initialValue: text)
        _had = State(initialValue: !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    private var calm: Bool { UIAccessibility.isReduceMotionEnabled }

    private var width: CGFloat { min(420, UIScreen.main.bounds.width - 24) }
    private static let top: CGFloat = 64 // below the verse counter

    var body: some View {
        let c = app.ui
        GeometryReader { g in
            let safeTop = g.safeAreaInsets.top
            ZStack(alignment: .top) {
                Color.black.opacity(shown ? 0.4 : 0)
                    .ignoresSafeArea()
                    .onTapGesture { app.closeNote(text) }

                VStack(alignment: .leading, spacing: 0) {
                    Text("YOUR NOTE · " + editing.ref.uppercased())
                        .font(.system(size: 12, weight: .bold)).tracking(1.2)
                        .foregroundStyle(c.subtext)
                        .padding(.horizontal, 2)
                        .padding(.bottom, 10)
                        .popIn(shown, delay: 0.07)
                    ZStack(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("Tap to write what this verse says to you…")
                                .font(.system(size: 17, design: .serif))
                                .foregroundStyle(c.subtext)
                                .padding(.horizontal, 14).padding(.vertical, 12)
                                .allowsHitTesting(false)
                        }
                        TextEditor(text: $text)
                            .font(.system(size: 17, design: .serif))
                            .foregroundStyle(c.text)
                            .scrollContentBackground(.hidden)
                            .onChange(of: text) { _, t in app.noteDraft = t }
                            .padding(.horizontal, 9).padding(.vertical, 4)
                            .accessibilityLabel("Your note on " + editing.ref)
                    }
                    .frame(minHeight: 96, maxHeight: min(300, g.size.height * 0.36))
                    .fixedSize(horizontal: false, vertical: true)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(c.track))
                    .popIn(shown, delay: 0.11)
                    HStack {
                        if had { pill("Delete", fill: c.track, ink: c.text) { app.closeNote("") } }
                        Spacer()
                        pill("Done", fill: c.text, ink: app.theme.isLight ? .white : Color(red: 0.11, green: 0.114, blue: 0.141)) {
                            app.closeNote(text)
                        }
                    }
                    .padding(.top, 14)
                    .popIn(shown, delay: 0.15)
                }
                .padding(16)
                .frame(width: width)
                // A touch of frosted glass, like the tab bar: the screen behind shows through, blurred.
                .background(
                    ZStack {
                        RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.ultraThinMaterial)
                        RoundedRectangle(cornerRadius: 24, style: .continuous).fill(c.sheet.opacity(0.74))
                    }
                    .environment(\.colorScheme, app.theme.isLight ? .light : .dark))
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(c.stroke, lineWidth: 1))
                // The shadow comes from a fixed outline, so it isn't redrawn from the card's pixels on every
                // frame of the grow (that halved the frame rate on an iPhone).
                .background(CardShadow(radius: 24).allowsHitTesting(false))
                .accessibilityElement(children: .contain)
                .padding(.top, NoteOverlay.top)
                // Grows out of the pencil and shrinks back into it. The overlay stays on screen while
                // it does: SwiftUI animates only a removed view's own transition, not those inside it.
                .scaleEffect(shown ? 1 : 0.4, anchor: anchor(safeTop: safeTop, screen: g.size))
                .opacity(shown ? 1 : 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .ignoresSafeArea(.keyboard)
        .onAppear {
            // No keyboard until you tap where you write. Bringing one up stalls the app for a moment (the
            // first time for most of a second), which made the card stutter as it grew; tapped, the card
            // is already still. (The timing workflow measured it: see PerfTests.)
            // Left alone, the phone runs this at 60 frames a second or less; the swipes ask for 120.
            if !calm { FastFrames.hold(0.6) }
            withAnimation(calm ? nil : .spring(response: 0.34, dampingFraction: 0.8)) { shown = true }
            if app.hitchLog { HitchMeter.shared.shown("note card") }
        }
        .onChange(of: app.noteLeaving) { _, leaving in
            if leaving {
                if !calm { FastFrames.hold(0.3) }
                withAnimation(calm ? nil : .easeIn(duration: 0.2)) { shown = false }
            }
        }
    }

    /// The pencil's centre, as a point of the card (the card is about 210 pt tall).
    private func anchor(safeTop: CGFloat, screen: CGSize) -> UnitPoint {
        let f = editing.from
        guard f != .zero else { return UnitPoint(x: 0.6, y: 1.8) }
        let left = (screen.width - width) / 2, top = safeTop + NoteOverlay.top
        return UnitPoint(x: (f.midX - left) / width, y: (f.midY - top) / 210)
    }

    private func pill(_ label: String, fill: Color, ink: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(ink)
                .padding(.horizontal, 16).padding(.vertical, 9)
                .background(Capsule().fill(fill))
        }
        .buttonStyle(BounceStyle())
    }
}

/// Asks the screen for 120 frames a second for a little while, as the swipes do with their own display
/// links. SwiftUI's animations don't ask on their own, so on a ProMotion iPhone they ran at 60 or less.
final class FastFrames: NSObject {
    private static let shared = FastFrames()
    private var link: CADisplayLink?
    private var until: CFTimeInterval = 0

    static func hold(_ seconds: Double) {
        let s = shared
        s.until = max(s.until, CACurrentMediaTime() + seconds)
        guard s.link == nil else { return }
        let link = CADisplayLink(target: s, selector: #selector(tick))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 120, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        s.link = link
    }

    @objc private func tick(_ link: CADisplayLink) {
        if CACurrentMediaTime() >= until { link.invalidate(); self.link = nil }
    }
}

/// A card's drop shadow drawn from a set outline (a layer shadow path), which costs next to nothing to
/// draw, rather than worked out again from everything on the card each frame like SwiftUI's .shadow.
struct CardShadow: UIViewRepresentable {
    var radius: CGFloat

    final class Box: UIView {
        var corner: CGFloat = 24
        override func layoutSubviews() {
            super.layoutSubviews()
            layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: corner).cgPath
        }
    }

    func makeUIView(context: Context) -> Box {
        let v = Box()
        v.backgroundColor = .clear
        v.isUserInteractionEnabled = false
        v.layer.shadowColor = UIColor.black.cgColor
        v.layer.shadowOpacity = 0.25
        v.layer.shadowRadius = 12 // a CALayer's shadow radius blurs about twice as far as SwiftUI's
        v.layer.shadowOffset = CGSize(width: 0, height: 10)
        v.corner = radius
        return v
    }

    func updateUIView(_ v: Box, context: Context) {
        v.corner = radius
        v.setNeedsLayout()
    }
}
