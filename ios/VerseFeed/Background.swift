import SwiftUI
import UIKit
import QuartzCore

/// Drives the shared background: the Colorful palette (blended verse to verse as you swipe) and
/// the parallax "travel" that moves glows and bubbles with the scroll.
final class Backdrop: NSObject, ObservableObject {
    @Published var palette = Palettes.all[0]
    @Published var travel: Double = 0
    /// Bumped when the Custom theme's colours or bubbles change: the background draws them at once.
    var onCustom: (() -> Void)?
    func customChanged() { onCustom?() }

    private var travelBase: Double = 0
    private var lastTravel: Double = 0
    private var link: CADisplayLink?
    private var blendFrom = Palettes.all[0]
    private var blendTo = Palettes.all[0]
    private var blendStart: CFTimeInterval = 0
    private let blendDuration: CFTimeInterval = 0.45

    /// Called while swiping the feed: blend from one verse's palette toward the next by `t`.
    func update(from: PalettePair, to: PalettePair, t: Double, travel: Double) {
        if held { return } // a sideways swipe has the colours
        lastTravel = travel
        self.travel = travelBase + travel
        if link != nil {
            if t == 0 { return } // let a palette blend finish unless the user is dragging
            stopBlend()
        }
        palette = from.mix(to, t)
    }

    /// A new feed is starting: carry the parallax on from where the last one left it.
    func startSegment() {
        travelBase += lastTravel
        lastTravel = 0
    }

    /// Smoothly shifts the Colorful gradient to another palette (e.g. moving between screens).
    func animate(to p: PalettePair) {
        if held {
            heldTo = p
            return
        }
        guard p != palette else { return }
        stopBlend()
        if UIAccessibility.isReduceMotionEnabled {
            palette = p
            return
        }
        blendFrom = palette
        blendTo = p
        blendStart = CACurrentMediaTime()
        let l = CADisplayLink(target: self, selector: #selector(step))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        l.add(to: .main, forMode: .common)
        link = l
    }

    // A sideways swipe between screens: the colours follow the finger to the next screen's palette.
    private var held = false
    private var heldFrom = Palettes.all[0]
    private var heldBack = Palettes.all[0]
    private var heldTo: PalettePair?
    private var heldBase: Double = 0
    private var heldTravel: Double = 0

    func hold() {
        heldBack = link != nil ? blendTo : palette
        stopBlend()
        heldFrom = palette
        heldTo = nil
        heldBase = travelBase
        heldTravel = lastTravel
        held = true
    }

    /// `t` = how far the swipe has got, 0 to 1.
    func drag(_ t: Double) {
        if held, let to = heldTo { palette = heldFrom.mix(to, t) }
    }

    /// The swipe is over: on to the new screen's colours, or back to what there was.
    func release(_ there: Bool) {
        guard held else { return }
        held = false
        if !there {
            travelBase = heldBase
            lastTravel = heldTravel
            travel = travelBase + lastTravel
            animate(to: heldBack)
        } else if let to = heldTo {
            animate(to: to)
        }
    }

    @objc private func step() {
        let t = min(1, (CACurrentMediaTime() - blendStart) / blendDuration)
        palette = blendFrom.mix(blendTo, easeOut(t))
        if t >= 1 { stopBlend() }
    }

    private func stopBlend() {
        link?.invalidate()
        link = nil
    }
}

/// The backdrop behind every screen, in the chosen theme.
struct BackgroundView: View {
    let backdrop: Backdrop
    let style: ThemeStyle

    var body: some View {
        BubbleBackground(backdrop: backdrop, style: style)
            .ignoresSafeArea()
            .allowsHitTesting(false)
    }
}

private struct BubbleBackground: UIViewRepresentable {
    let backdrop: Backdrop
    let style: ThemeStyle

    func makeUIView(context: Context) -> BubbleView { BubbleView(backdrop: backdrop, style: style) }
    func updateUIView(_ v: BubbleView, context: Context) { v.style = style }
}

/// A gradient (the current verse's colours, or constant light or dark grey) with slowly rising,
/// heavily blurred bubbles that also shift with the scroll. Made of layers moved by a display link:
/// that costs next to nothing, and its clock keeps the whole screen at 120 Hz (a ProMotion iPhone
/// otherwise drops to 60 whenever it thinks nothing needs more).
final class BubbleView: UIView {
    private static let pace = 1.6 // how fast the bubbles rise and sway

    private struct Bubble {
        var x: Double, y: Double, r: Double, speed: Double, phase: Double, sway: Double, depth: Double, alpha: Double
    }

    private let backdrop: Backdrop
    private let fill = CAGradientLayer()
    private var bubbles: [Bubble] = []
    private var glows: [CAGradientLayer] = []
    private var shown: PalettePair?
    private var link: CADisplayLink?

    var style: ThemeStyle {
        didSet { if style != oldValue { customChanged() } }
    }

    init(backdrop: Backdrop, style: ThemeStyle) {
        self.backdrop = backdrop
        self.style = style
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        clipsToBounds = true
        layer.addSublayer(fill)
        backdrop.onCustom = { [weak self] in self?.customChanged() }
        pace = Custom.speed(style)
        build()
    }

    // The bubbles' speed, kept smooth when it changes.
    private var pace = 1.0, since = Date.timeIntervalSinceReferenceDate
    private lazy var timeShift = since * BubbleView.pace // the bubbles' clock where `since` was

    private func customChanged() {
        let now = Date.timeIntervalSinceReferenceDate
        timeShift += (now - since) * BubbleView.pace * pace
        since = now
        pace = Custom.speed(style)
        build()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        link?.invalidate()
        link = nil
        guard window != nil else { return }
        let l = CADisplayLink(target: self, selector: #selector(tick))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 120, maximum: 120, preferred: 120)
        l.add(to: .main, forMode: .common)
        link = l
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        build()
    }

    /// `own`: a colour of your own (or Custom), which shows a little stronger than the usual white.
    private static func make(light: Bool, own: Bool, count: Int) -> [Bubble] {
        var rng = SplitMix64(seed: 7)
        func rnd() -> Double { Double(rng.next() >> 11) / Double(1 << 53) }
        let peak = own ? 0.3 : light ? 0.9775 : 0.115
        return (0..<count).map { _ in
            let depth = 0.25 + rnd() * 0.75
            let core = 0.04 + 0.16 * depth * rnd() + 0.03 * depth
            return Bubble(x: rnd(), y: rnd(), r: core * 2.4, speed: 5 + 14 * depth, phase: rnd() * 6.283,
                          sway: 6 + 10 * rnd(), depth: depth, alpha: peak * (0.6 + 0.4 * rnd()))
        }
    }

    /// The colours and sizes; only the positions change from frame to frame.
    private func build() {
        let W = Double(bounds.width), H = Double(bounds.height)
        guard W > 0, H > 0 else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fill.frame = bounds
        // From the top left corner, at right angles in real points (a gradient layer's own are skewed).
        let lean = style == .colorful || style == .custom ? 1.0 : 0.35
        let across = lean * W * W, down = H * H, length = lean * lean * W * W + H * H
        let a = across / length, b = down / length, k = 1 / (a * a + b * b)
        fill.startPoint = .zero
        fill.endPoint = CGPoint(x: a * k, y: b * k)
        let custom = style == .custom, color = Custom.bubbles(style)
        let want = Custom.count(style)
        if glows.count != want {
            glows.forEach { $0.removeFromSuperlayer() }
            glows = (0..<want).map { _ in
                let g = CAGradientLayer()
                g.type = .radial
                g.startPoint = CGPoint(x: 0.5, y: 0.5)
                g.endPoint = CGPoint(x: 1, y: 1)
                g.locations = [0, 0.2, 0.4, 0.6, 0.8, 1]
                layer.addSublayer(g)
                return g
            }
        }
        bubbles = BubbleView.make(light: style == .blurLight, own: custom || color != Custom.defaultBubbles, count: want)
        let unit = min(W, H)
        let tint = RGB.hex(color)
        for (g, o) in zip(glows, bubbles) {
            let d = 2 * o.r * unit
            g.bounds = CGRect(x: 0, y: 0, width: d, height: d)
            g.colors = [1, 0.88, 0.61, 0.32, 0.12, 0].map { UIColor(red: tint.r, green: tint.g, blue: tint.b, alpha: o.alpha * $0).cgColor }
        }
        if custom {
            let e = Custom.ends(Custom.background)
            fill.locations = nil
            fill.colors = [e.a, e.b].map { UIColor(red: $0.r, green: $0.g, blue: $0.b, alpha: 1).cgColor }
        }
        shown = nil
        paint()
        CATransaction.commit()
    }

    @objc private func tick() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        paint()
        CATransaction.commit()
    }

    private func paint() {
        let W = Double(bounds.width), H = Double(bounds.height)
        guard W > 0, H > 0, glows.count == bubbles.count else { return }
        if style == .colorful {
            let p = backdrop.palette
            if shown != p {
                shown = p
                fill.locations = nil
                fill.colors = [p.a, p.b].map { UIColor(red: $0.r, green: $0.g, blue: $0.b, alpha: 1).cgColor }
            }
        } else if style == .custom {
            shown = backdrop.palette // drawn in build()
        } else if shown == nil {
            shown = backdrop.palette
            let grey: [(Double, Double, Double)] = style == .blurDark
                ? [(0.165, 0.173, 0.192), (0.09, 0.094, 0.106), (0.039, 0.039, 0.047)]
                : [(0.988, 0.988, 0.992), (0.937, 0.945, 0.957), (0.878, 0.89, 0.91)]
            fill.locations = [0, 0.5, 1]
            fill.colors = grey.map { UIColor(red: $0.0, green: $0.1, blue: $0.2, alpha: 1).cgColor }
        }
        let time = timeShift + (Date.timeIntervalSinceReferenceDate - since) * BubbleView.pace * pace
        let travel = backdrop.travel, unit = min(W, H)
        for (g, o) in zip(glows, bubbles) {
            let r = o.r * unit, span = H + 2 * r
            var y = (o.y * span - time * o.speed - travel * o.depth * H * 0.35).truncatingRemainder(dividingBy: span)
            if y < 0 { y += span }
            g.position = CGPoint(x: o.x * W + sin(time * 0.35 + o.phase) * o.sway, y: y - r)
        }
    }
}
