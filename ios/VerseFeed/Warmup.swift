import QuartzCore
import UIKit

/// The first time an app brings up the keyboard, iOS loads the text system (the keyboard, its
/// dictionaries, autocorrection), which freezes the screen for up to a second. Doing it once, unseen,
/// right after launch keeps that freeze out of the note card's animation.
enum KeyboardWarmup {
    static func run(log: Bool = false) {
        let t0 = CACurrentMediaTime()
        defer { if log { HitchMeter.shared.note(String(format: "keyboard warm-up took %.0f ms", (CACurrentMediaTime() - t0) * 1000)) } }
        guard let w = UIApplication.shared.connectedScenes.compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first else {
            if log { HitchMeter.shared.note("keyboard warm-up: no window yet") }
            return
        }
        let v = UITextView(frame: CGRect(x: -400, y: -400, width: 40, height: 40))
        v.font = UIFont(descriptor: UIFont.systemFont(ofSize: 17).fontDescriptor.withDesign(.serif) ?? UIFont.systemFont(ofSize: 17).fontDescriptor, size: 17)
        v.alpha = 0
        w.addSubview(v)
        // Brought up and put away in the same moment, so the keyboard never shows.
        UIView.performWithoutAnimation {
            v.becomeFirstResponder()
            v.resignFirstResponder()
        }
        v.removeFromSuperview()
    }
}
