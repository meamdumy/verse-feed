import QuartzCore
import UIKit

/// Test runs only (launched with -hitchlog): how long each frame took, so a UI test can tell whether
/// something stalls the screen. A frame that takes more than about two refreshes is a visible stutter.
final class HitchMeter: NSObject {
    static let shared = HitchMeter()
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private var gaps: [Double] = [] // milliseconds between frames

    func start() {
        guard link == nil else { return }
        let l = CADisplayLink(target: self, selector: #selector(tick(_:)))
        l.add(to: .main, forMode: .common)
        link = l
    }

    @objc private func tick(_ l: CADisplayLink) {
        if last > 0 { gaps.append((l.timestamp - last) * 1000) }
        last = l.timestamp
    }

    func reset() {
        gaps.removeAll()
        last = 0
    }

    /// "frames, the four slowest (ms), how many took over 34 ms and the time lost to them".
    func report() -> String {
        let slow = gaps.filter { $0 > 34 }
        let worst = gaps.sorted(by: >).prefix(4).map { String(format: "%.0f", $0) }.joined(separator: "/")
        return String(format: "frames %d | worst %@ ms | over 34 ms: %d | lost %.0f ms",
                      gaps.count, worst, slow.count, slow.reduce(0) { $0 + $1 - 16.7 })
    }
}
