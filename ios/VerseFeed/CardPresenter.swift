import SwiftUI
import UIKit
import QuartzCore

/// A card over the screen (your note, comparing translations) that grows out of the button it came from
/// while the screen dims, and shrinks back into it. The card is SwiftUI, but its growing and shrinking
/// are Core Animation's: the system's render server plays them at the screen's full rate (120 frames a
/// second on a ProMotion iPhone) without SwiftUI working out the card again on every frame, which is
/// what held the note card to 45-60.
struct CardPresenter<Card: View>: UIViewRepresentable {
    /// The middle of the button it grows out of, in window points (nil: from above).
    let from: CGPoint?
    let leaving: Bool
    let onDim: () -> Void
    let card: Card

    func makeUIView(context: Context) -> CardHostView {
        CardHostView(card: AnyView(card), from: from, onDim: onDim)
    }

    func updateUIView(_ v: CardHostView, context: Context) {
        v.onDim = onDim
        if leaving { v.leave() }
    }
}

final class CardHostView: UIView {
    private let dim = UIView()
    private let host: UIHostingController<AnyView>
    private let from: CGPoint?
    var onDim: () -> Void
    private var top: NSLayoutConstraint?
    private var appeared = false, left = false

    static let width = min(420, UIScreen.main.bounds.width - 24)
    private var calm: Bool { UIAccessibility.isReduceMotionEnabled }

    init(card: AnyView, from: CGPoint?, onDim: @escaping () -> Void) {
        host = UIHostingController(rootView: card)
        self.from = from
        self.onDim = onDim
        super.init(frame: .zero)
        backgroundColor = .clear
        dim.backgroundColor = UIColor.black.withAlphaComponent(0.4)
        dim.alpha = 0
        addSubview(dim)
        dim.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapDim)))
        let v = host.view!
        v.backgroundColor = .clear
        host.sizingOptions = .intrinsicContentSize
        host.safeAreaRegions = [] // the keyboard never moves it (it sits clear of the keyboard already)
        v.translatesAutoresizingMaskIntoConstraints = false
        v.alpha = 0
        addSubview(v)
        let t = v.topAnchor.constraint(equalTo: topAnchor, constant: 110)
        top = t
        NSLayoutConstraint.activate([
            t,
            v.centerXAnchor.constraint(equalTo: centerXAnchor),
            v.widthAnchor.constraint(equalToConstant: CardHostView.width),
        ])
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    @objc private func tapDim() { onDim() }

    override func layoutSubviews() {
        super.layoutSubviews()
        dim.frame = bounds
        // Under the verse counter, where the keyboard never covers it.
        top?.constant = (window?.safeAreaInsets.top ?? 47) + 64
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil, !appeared else { return }
        appeared = true
        layoutIfNeeded()
        appear()
    }

    /// Scaled by `s` about the button it grows out of.
    private func grown(_ s: CGFloat) -> CATransform3D {
        let v = host.view!
        let p = from.map { convert($0, from: nil) } ?? CGPoint(x: v.center.x, y: v.frame.minY)
        let d = CGPoint(x: p.x - v.center.x, y: p.y - v.center.y)
        var t = CATransform3DMakeTranslation(-d.x, -d.y, 0)
        t = CATransform3DConcat(t, CATransform3DMakeScale(s, s, 1))
        return CATransform3DConcat(t, CATransform3DMakeTranslation(d.x, d.y, 0))
    }

    private static func fast(_ a: CAAnimation) -> CAAnimation {
        a.preferredFrameRateRange = CAFrameRateRange(minimum: 80, maximum: 120, preferred: 120)
        return a
    }

    private func appear() {
        let v = host.view!
        FastFrames.hold(0.7)
        v.alpha = 1
        dim.alpha = 1
        guard !calm else { return }
        // The same spring as before (response 0.34, damping 0.8), as Core Animation's own.
        let spring = CASpringAnimation(keyPath: "transform")
        spring.mass = 1
        spring.stiffness = pow(2 * .pi / 0.34, 2)
        spring.damping = 2 * 0.8 * (2 * .pi / 0.34)
        spring.fromValue = NSValue(caTransform3D: grown(0.4))
        spring.toValue = NSValue(caTransform3D: CATransform3DIdentity)
        spring.duration = spring.settlingDuration
        v.layer.add(CardHostView.fast(spring), forKey: "grow")
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0
        fade.toValue = 1
        fade.duration = 0.2
        fade.timingFunction = CAMediaTimingFunction(name: .easeOut)
        v.layer.add(CardHostView.fast(fade), forKey: "fade")
        let dimIn = CABasicAnimation(keyPath: "opacity")
        dimIn.fromValue = 0
        dimIn.toValue = 1
        dimIn.duration = 0.22
        dimIn.timingFunction = CAMediaTimingFunction(controlPoints: 0.37, 0, 0.63, 1)
        dim.layer.add(CardHostView.fast(dimIn), forKey: "fade")
    }

    /// Shrinks back into the button while the dimming lifts.
    func leave() {
        guard !left else { return }
        left = true
        isUserInteractionEnabled = false
        let v = host.view!
        guard !calm else {
            v.alpha = 0
            dim.alpha = 0
            return
        }
        FastFrames.hold(0.35)
        let shrink = CABasicAnimation(keyPath: "transform")
        shrink.fromValue = NSValue(caTransform3D: v.layer.presentation()?.transform ?? CATransform3DIdentity)
        shrink.toValue = NSValue(caTransform3D: grown(0.4))
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 1
        fade.toValue = 0
        let group = CAAnimationGroup()
        group.animations = [shrink, fade]
        group.duration = 0.2
        group.timingFunction = CAMediaTimingFunction(name: .easeIn)
        v.layer.transform = grown(0.4)
        v.alpha = 0
        v.layer.removeAnimation(forKey: "grow")
        v.layer.add(CardHostView.fast(group), forKey: "leave")
        let dimOut = CABasicAnimation(keyPath: "opacity")
        dimOut.fromValue = dim.layer.presentation()?.opacity ?? 1
        dimOut.toValue = 0
        dimOut.duration = 0.2
        dimOut.timingFunction = CAMediaTimingFunction(controlPoints: 0.37, 0, 0.63, 1)
        dim.alpha = 0
        dim.layer.add(CardHostView.fast(dimOut), forKey: "fade")
    }
}

/// The glass a card sits on, its outline and its shadow (drawn from a fixed outline, so it costs nothing to draw).
struct CardGlass: ViewModifier {
    @EnvironmentObject var app: AppState

    func body(content: Content) -> some View {
        let c = app.ui
        content
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: 24, style: .continuous).fill(c.sheet.opacity(0.74))
                }
                .environment(\.colorScheme, app.theme.isLight ? .light : .dark))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(c.stroke, lineWidth: 1))
            .background(CardShadow(radius: 24).allowsHitTesting(false))
    }
}

// MARK: - Comparing translations

/// The verse being compared, and where its button is (the card grows out of it).
struct CompareInfo: Equatable {
    let verse: Int
    let from: CGRect
}

extension Bible {
    private static var otherTexts: [Translation: [String: String]] = [:]
    private static let otherLock = NSLock()

    /// A translation's verses by reference ("JHN 3:16"), read only for comparing (off the main thread).
    static func texts(_ t: Translation) -> [String: String] {
        otherLock.lock()
        if let m = otherTexts[t] {
            otherLock.unlock()
            return m
        }
        otherLock.unlock()
        var m: [String: String] = [:]
        let url = Bundle.main.url(forResource: t.file, withExtension: "txt")
        let content = url.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
        for raw in content.split(whereSeparator: { $0 == "\n" || $0 == "\r\n" || $0 == "\r" }) {
            var line = Substring(raw)
            if line.first == "\u{FEFF}" { line = line.dropFirst() }
            guard let a = line.firstIndex(of: " ") else { continue }
            let after = line[line.index(after: a)...]
            guard let b = after.firstIndex(of: " ") else { continue }
            let text = after[after.index(after: b)...].trimmingCharacters(in: .whitespaces)
            if !text.isEmpty { m[String(line[..<b])] = text }
        }
        otherLock.lock()
        otherTexts[t] = m
        otherLock.unlock()
        return m
    }

    /// "JHN 3:16" for verse i.
    func key(_ i: Int) -> String {
        let code = codes.first { $0.value == book[i] }?.key ?? ""
        return "\(code) \(chapter[i]):\(verse[i])"
    }
}

struct CompareOverlay: View {
    @EnvironmentObject var app: AppState
    let bible: Bible
    let compare: CompareInfo

    var body: some View {
        CardPresenter(from: compare.from == .zero ? nil : CGPoint(x: compare.from.midX, y: compare.from.midY),
                      leaving: app.compareLeaving, onDim: { app.closeCompare() },
                      card: CompareCard(bible: bible, verse: compare.verse).environmentObject(app))
            .ignoresSafeArea()
    }
}

/// A verse in both translations, one above the other.
private struct CompareCard: View {
    @EnvironmentObject var app: AppState
    let bible: Bible
    let verse: Int
    @State private var other: String?

    var body: some View {
        let c = app.ui, ref = bible.ref(verse)
        VStack(alignment: .leading, spacing: 10) {
            Text("COMPARE \u{00B7} " + ref.uppercased())
                .font(.app(size: 12, weight: .bold)).tracking(1.2)
                .foregroundStyle(c.subtext)
                .padding(.horizontal, 2)
            ForEach(Translation.allCases) { t in
                VStack(alignment: .leading, spacing: 6) {
                    Text(t.abbr + " \u{00B7} " + t.title + (t == bible.translation ? " \u{00B7} reading" : ""))
                        .font(.app(size: 12, weight: .bold)).tracking(0.4)
                        .foregroundStyle(c.subtext)
                    Text(t == bible.translation ? bible.text[verse] : (other ?? "\u{2026}"))
                        .font(.app(size: 18, design: .serif))
                        .lineSpacing(4)
                        .foregroundStyle(c.text)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 14).padding(.top, 12).padding(.bottom, 14)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(c.track))
            }
            HStack {
                Spacer()
                Button { app.closeCompare() } label: {
                    Text("Done").font(.app(size: 14, weight: .bold))
                        .foregroundStyle(app.theme.isLight ? Color.white : Color(red: 0.11, green: 0.114, blue: 0.141))
                        .padding(.horizontal, 16).padding(.vertical, 9)
                        .background(Capsule().fill(c.text))
                }
                .buttonStyle(BounceStyle())
                .accessibilityIdentifier("CompareDone")
            }
            .padding(.top, 4)
        }
        .padding(16)
        .modifier(CardGlass())
        .accessibilityElement(children: .contain)
        .onAppear {
            let t: Translation = bible.translation == .web ? .bsb : .web, key = bible.key(verse)
            DispatchQueue.global(qos: .userInitiated).async {
                let s = Bible.texts(t)[key] ?? "Not in the \(t.title)"
                DispatchQueue.main.async { other = s }
            }
        }
    }
}

extension AppState {
    /// Both translations of a verse, on a card grown out of its compare button.
    func openCompare(_ verse: Int, from: CGRect) {
        guard compare == nil, noteEditing == nil else { return }
        compareLeaving = false
        compare = CompareInfo(verse: verse, from: from)
        if hitchLog { HitchMeter.shared.mark("compare card open") }
    }

    func closeCompare() {
        guard compare != nil, !compareLeaving else { return }
        compareLeaving = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) { [weak self] in
            guard let self, self.compareLeaving else { return }
            self.compare = nil
            self.compareLeaving = false
        }
    }
}
