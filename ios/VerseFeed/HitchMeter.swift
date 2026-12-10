import QuartzCore
import UIKit

/// Test runs only (launched with -hitchlog): how long each frame took around the moments that matter
/// (a note card opening, a page sliding in), and how long after a finger lifted something showed up,
/// written to Documents/hitch.txt for the timing workflow. A frame that takes more than about two
/// refreshes is a visible stutter.
final class HitchMeter: NSObject, UIGestureRecognizerDelegate {
    static let shared = HitchMeter()
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private var frames: [(at: CFTimeInterval, ms: Double)] = []
    private static let window: CFTimeInterval = 1.6
    private var touchUp: CFTimeInterval = 0 // when a finger last lifted (UITouch time is CACurrentMediaTime's)
    private var waiting: String? // something asked to be shown: logged with the first frame drawn after it

    func start() {
        guard link == nil else { return }
        NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillShowNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            self.note(String(format: "keyboard starts coming up %.0f ms after the touch", (CACurrentMediaTime() - self.touchUp) * 1000))
            self.mark("keyboard")
        }
        NotificationCenter.default.addObserver(forName: UIResponder.keyboardDidShowNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self else { return }
            self.note(String(format: "keyboard fully up %.0f ms after the touch", (CACurrentMediaTime() - self.touchUp) * 1000))
        }
        let a = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        write("== launch " + ["noautocorrect", "uikitnote"].filter { a[$0] != nil }.joined(separator: " ") + "\n")
        if let w = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first {
            let spy = TouchSpy { [weak self] t in self?.touchUp = t }
            spy.delegate = self
            w.addGestureRecognizer(spy)
        }
        let l = CADisplayLink(target: self, selector: #selector(tick(_:)))
        l.add(to: .main, forMode: .common)
        link = l
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }

    @objc private func tick(_ l: CADisplayLink) {
        if last > 0 { frames.append((l.timestamp, (l.timestamp - last) * 1000)) }
        last = l.timestamp
        if frames.count > 4000 { frames.removeFirst(2000) }
        if let w = waiting { // this frame is the first with it on screen
            waiting = nil
            note(String(format: "%@ on screen %.0f ms after the touch", w, (l.targetTimestamp - touchUp) * 1000))
        }
    }

    /// Something was just put on screen: logs, with the next frame, how long after the touch that was.
    func shown(_ what: String) {
        guard link != nil else { return }
        waiting = what
    }

    /// Something just started: reports the frames of the next 1.6 s.
    func mark(_ name: String) {
        guard link != nil else { return }
        let from = CACurrentMediaTime()
        DispatchQueue.main.asyncAfter(deadline: .now() + HitchMeter.window + 0.1) {
            let inside = self.frames.filter { $0.at > from && $0.at <= from + HitchMeter.window }
            let gaps = inside.map(\.ms), slow = gaps.filter { $0 > 34 }
            let worst = gaps.sorted(by: >).prefix(4).map { String(format: "%.0f", $0) }.joined(separator: "/")
            // When each slow frame ended, from the moment marked, and how long it took.
            let when = inside.filter { $0.ms > 34 }.map { String(format: "%.2fs:%.0f", $0.at - from, $0.ms) }.joined(separator: " ")
            let head = String(format: ": frames %d | worst ", gaps.count)
            let tail = String(format: " ms | over 34 ms: %d | lost %.0f ms | ", slow.count, slow.reduce(0) { $0 + $1 - 16.7 })
            self.write(name + head + worst + tail + when + "\n")
        }
    }

    /// A line of its own, with the time since launch.
    func note(_ s: String) {
        write(String(format: "%.2fs ", CACurrentMediaTime() - HitchMeter.launched) + s + "\n")
    }

    private static let launched = CACurrentMediaTime()

    private func write(_ line: String) {
        print("HITCH " + line, terminator: "")
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("hitch.txt")
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile()
            h.write(Data(line.utf8))
            try? h.close()
        } else {
            try? Data(line.utf8).write(to: url)
        }
    }
}

/// Notes when a finger lifts, anywhere, without taking part in anything.
private final class TouchSpy: UIGestureRecognizer {
    private let up: (CFTimeInterval) -> Void

    init(_ up: @escaping (CFTimeInterval) -> Void) {
        self.up = up
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        if let t = touches.first { up(t.timestamp) }
        state = .failed
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { state = .failed }
}
