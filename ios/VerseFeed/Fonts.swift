import SwiftUI
import UIKit
import CoreText

/// The text size and font Settings chose, for every word in the app. SwiftUI text uses `.app(size:)`
/// instead of `.system(size:)`; UIKit text uses `Fonts.ui`. An imported font (a .ttf or .otf kept in the
/// app's Documents) replaces both the sans-serif and the serif.
enum Fonts {
    static let scaleKey = "text_scale", fontKey = "font", linesKey = "verse_lines", listKey = "fonts"

    /// 0.8 to 1.5; 1 unless changed.
    private(set) static var scale: CGFloat = 1
    /// The PostScript name of the imported font in use, if any.
    private(set) static var custom: String?

    static func load() {
        let d = UserDefaults.standard
        let s = d.object(forKey: scaleKey) == nil ? 100 : d.integer(forKey: scaleKey)
        scale = CGFloat(max(80, min(150, s))) / 100
        custom = nil
        let id = d.string(forKey: fontKey) ?? ""
        if !id.isEmpty, let f = imported.first(where: { $0.id == id }), let name = register(f.id) { custom = name }
    }

    /// A verse page's most lines (3 to 12; 6 unless changed).
    static var lines: Int {
        let d = UserDefaults.standard
        return d.object(forKey: linesKey) == nil ? 6 : max(3, min(12, d.integer(forKey: linesKey)))
    }

    // MARK: imported fonts

    struct Imported: Codable, Equatable {
        let id: String // the file's name in Documents/fonts
        let name: String // as it's shown
    }

    static var imported: [Imported] {
        get {
            guard let data = UserDefaults.standard.data(forKey: listKey),
                  let list = try? JSONDecoder().decode([Imported].self, from: data) else { return [] }
            return list
        }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: listKey) }
    }

    static var folder: URL {
        let u = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("fonts")
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    private static var registered: [String: String] = [:] // file -> PostScript name

    /// Makes the font in this file usable (once); its PostScript name, or nil if it isn't a font.
    @discardableResult
    static func register(_ file: String) -> String? {
        if let n = registered[file] { return n }
        let url = folder.appendingPathComponent(file)
        guard let descs = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [CTFontDescriptor],
              let first = descs.first,
              let name = CTFontDescriptorCopyAttribute(first, kCTFontNameAttribute) as? String else { return nil }
        var error: Unmanaged<CFError>?
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) // fails harmlessly if already registered
        registered[file] = name
        return name
    }

    /// A font file from the phone: copied into the app, then the font of the whole app. Its shown name, or nil.
    static func importFont(from url: URL) -> String? {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let id = String(Int(Date().timeIntervalSince1970 * 1000), radix: 36) + "." + (url.pathExtension.isEmpty ? "ttf" : url.pathExtension.lowercased())
        let dest = folder.appendingPathComponent(id)
        guard let data = try? Data(contentsOf: url), data.count < 30_000_000, (try? data.write(to: dest)) != nil else { return nil }
        guard register(id) != nil else {
            try? FileManager.default.removeItem(at: dest)
            return nil
        }
        var name = url.deletingPathExtension().lastPathComponent
            .replacingOccurrences(of: "-", with: " ").replacingOccurrences(of: "_", with: " ")
            .trimmingCharacters(in: .whitespaces)
        if name.isEmpty { name = "Font" }
        if name.count > 40 { name = String(name.prefix(40)) }
        imported = imported + [Imported(id: id, name: name)]
        UserDefaults.standard.set(id, forKey: fontKey)
        return name
    }

    static func remove(_ f: Imported) {
        imported = imported.filter { $0 != f }
        try? FileManager.default.removeItem(at: folder.appendingPathComponent(f.id))
        if UserDefaults.standard.string(forKey: fontKey) == f.id { UserDefaults.standard.set("", forKey: fontKey) }
        registered[f.id] = nil
    }

    // MARK: fonts

    /// UIKit's version of `.app(size:weight:design:)`.
    static func ui(_ size: CGFloat, weight: UIFont.Weight = .regular, serif: Bool = false) -> UIFont {
        let s = size * scale
        if let custom, let f = UIFont(name: custom, size: s) {
            if weight >= .semibold, let d = f.fontDescriptor.withSymbolicTraits(.traitBold) { return UIFont(descriptor: d, size: s) }
            return f
        }
        let base = UIFont.systemFont(ofSize: s, weight: weight)
        if serif, let d = base.fontDescriptor.withDesign(.serif) { return UIFont(descriptor: d, size: s) }
        return base
    }
}

extension Font {
    /// The app's font at the size Settings chose: the system font (or serif), or the one you imported.
    static func app(size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default) -> Font {
        let s = size * Fonts.scale
        if let c = Fonts.custom { return Font.custom(c, fixedSize: s).weight(weight) }
        return .system(size: s, weight: weight, design: design)
    }
}
