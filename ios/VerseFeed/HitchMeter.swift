import QuartzCore
import UIKit

/// Test runs only (launched with -hitchlog): how long each frame took around the moments that matter
/// (a note card opening, a page sliding in), written to Documents/hitch.txt for the timing workflow.
/// A frame that takes more than about two refreshes is a visible stutter.
final class HitchMeter: NSObject {
    static let shared = HitchMeter()
    private var link: CADisplayLink?
    private var last: CFTimeInterval = 0
    private var frames: [(at: CFTimeInterval, ms: Double)] = []
    private static let window: CFTimeInterval = 1.6

    func start() {
        guard link == nil else { return }
        let args = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        let variant = ["nowarm", "nofocus", "rootkb"].filter { args[$0] != nil }.joined(separator: "+")
        // A keyboard showing at a moment nothing asked for one (the warm-up must never show it).
        NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillShowNotification, object: nil, queue: .main) { [weak self] _ in
            self?.note("keyboard will show")
        }
        write("== launch (" + (variant.isEmpty ? "as is" : variant) + ")\n")
        let l = CADisplayLink(target: self, selector: #selector(tick(_:)))
        l.add(to: .main, forMode: .common)
        link = l
    }

    @objc private func tick(_ l: CADisplayLink) {
        if last > 0 { frames.append((l.timestamp, (l.timestamp - last) * 1000)) }
        last = l.timestamp
        if frames.count > 4000 { frames.removeFirst(2000) }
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
