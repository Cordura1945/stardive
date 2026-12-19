import Foundation

/// Stable system-app names. Only exact aliases match; no fuzzy App Store search.
public enum SystemApps {
    private static let aliases: [(String, [String])] = [
        ("com.apple.Preferences", ["settings", "apple settings", "ios settings", "einstellungen", "iphone einstellungen", "preferences"]),
        ("com.apple.mobilesafari", ["safari", "apple safari"]),
        ("com.apple.camera", ["camera", "kamera", "apple camera"]),
        ("com.apple.calculator", ["calculator", "rechner", "taschenrechner", "apple calculator"]),
        ("com.apple.mobiletimer", ["clock", "uhr"]),
        ("com.apple.mobilenotes", ["notes", "notizen"]),
        ("com.apple.mobilecal", ["calendar", "kalender"]),
        ("com.apple.Maps", ["maps", "apple maps", "karten", "apple karten"]),
        ("com.apple.weather", ["weather", "wetter"]),
        ("com.apple.mobileslideshow", ["photos", "fotos"]),
        ("com.apple.MobileSMS", ["messages", "nachrichten"]),
        ("com.apple.mobilemail", ["mail", "apple mail"]),
        ("com.apple.MobileAddressBook", ["contacts", "kontakte"]),
        ("com.apple.DocumentsApp", ["files", "dateien"])
    ]

    public static func bundleID(for name: String) -> String? {
        var key = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if key.hasPrefix("the ") { key.removeFirst(4) }
        for article in ["die ", "den ", "das "] where key.hasPrefix(article) {
            key.removeFirst(article.count)
            break
        }
        if key.hasSuffix(" app") { key.removeLast(4) }
        return aliases.first { $0.0.lowercased() == key || $0.1.contains(key) }?.0
    }

    /// Match a complete explicit request to open one known app, not an instruction chain.
    public static func requestedApp(in command: String) -> String? {
        for prefix in ["open ", "launch ", "öffne ", "oeffne ", "starte "] where command.hasPrefix(prefix) {
            return bundleID(for: String(command.dropFirst(prefix.count)))
        }
        return nil
    }
}
