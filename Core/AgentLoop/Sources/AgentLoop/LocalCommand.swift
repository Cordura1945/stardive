import Foundation
import StardiveProtocol

/// An utterance the loop acts on itself, at once, without asking the model.
///
/// A command is recognised only when it is the whole utterance after normalising: case and
/// punctuation are ignored, filler words ("please", "okay", "now", "just", "um", "uh") are
/// dropped and an immediately repeated word counts once, so "Stop!", "please stop" and
/// "stop stop stop" all stop. A longer instruction that merely contains a command, such as
/// "stop the timer" or "scroll down and tap Save", goes to the model.
///
/// "Go back" is deliberately absent: iOS has no universal back, so the model handles it.
enum LocalCommand: Equatable, Sendable {
    /// Halt the current task and any countdown.
    case stop
    /// Press Home.
    case home
    /// Reveal content further down the page.
    case scrollDown
    /// Reveal content further up the page.
    case scrollUp

    case openApp(String)
    /// A read-only search in the default browser, without sending a screenshot to a model.
    case webSearch(String)

    init?(utterance: String, allowAppLaunch: Bool = false, allowWebSearch: Bool = false) {
        let command = Self.normalised(utterance)
        switch command {
        case "stopp", "abbrechen", "abbruch", "stop", "stop it", "cancel", "cancel it", "cancel that", "never mind", "nevermind":
            self = .stop
        case "home", "go home", "zum homebildschirm", "geh zum homebildschirm", "zum startbildschirm":
            self = .home
        case "scroll down", "scrolle nach unten", "scroll nach unten":
            self = .scrollDown
        case "scroll up", "scrolle nach oben", "scroll nach oben":
            self = .scrollUp
        default:
            if allowAppLaunch, let id = SystemApps.requestedApp(in: command) {
                self = .openApp(id)
            } else if allowWebSearch, let query = Self.webQuery(utterance) {
                self = .webSearch(query)
            } else { return nil }
        }
    }

    /// Explicit web-search verbs, plus common weather queries phrased as "suche nach" / "search for".
    /// Preserve the user's spelling and punctuation; never treat a multi-step task as a search.
    private static func webQuery(_ utterance: String) -> String? {
        let cleaned = utterance.trimmingCharacters(in: .whitespacesAndNewlines)
        let prefix = #"(?i)^(?:(?:bitte|please|okay|ok),?\s+)*(?:suche\s+(?:(?:im\s+internet|im\s+web)\s+)?nach|search\s+(?:the\s+web\s+)?for|google(?:\s+nach)?)(?:\s+|:\s*)"#
        guard let range = cleaned.range(of: prefix, options: .regularExpression) else { return nil }
        let query = String(cleaned[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty, query.count <= 1000, !query.contains("\n"), !query.contains("\r") else { return nil }
        // A bare "search for" might mean a private in-app search. Only the user's clear
        // web/weather requests bypass context-aware processing.
        let verb = normalised(String(cleaned[..<range.upperBound]))
        let explicitWeb = verb.contains("google") || verb.contains("internet") || verb.contains("web")
        let weather = #"(?i)^(?:(?:dem|das|der|die|den|the)\s+)?(?:wetter(?:vorhersage|bericht)?|weather(?:\s+forecast)?)\b"#
        guard explicitWeb || query.range(of: weather, options: .regularExpression) != nil else { return nil }
        // Keep instructions to act in another app, post, send, buy, etc. on the usual guarded model path.
        let chained = #"(?i)\b(?:und|and|dann|then|anschließend|danach)\s+(?:öffne|oeffne|starte|suche|tippe|klicke|sende|schicke|lösche|kaufe|poste|schreibe|rufe|zeige|lies|open|tap|click|send|delete|buy|post|write|call|read|show|search)\b"#
        let scoped = #"(?i)\b(?:in\s+(?:der|den|dieser|diesem|dieser\s+app|meinen|meiner)|in\s+(?:safari|chrome|einstellungen|kontakte|nachrichten|fotos|maps|whatsapp|instagram|settings|contacts|messages|photos)|on\s+(?:instagram|facebook|whatsapp|this\s+page)|in\s+(?:this|the\s+current|my)\s+(?:app|page|messages|contacts|photos))\b"#
        guard query.range(of: chained, options: .regularExpression) == nil,
              query.range(of: scoped, options: .regularExpression) == nil else { return nil }
        return query
    }

    private static let filler: Set<String> = ["please", "ok", "okay", "now", "just", "um", "uh", "bitte"]

    /// Lower-case words joined by single spaces, without punctuation, filler or stutters.
    static func normalised(_ utterance: String) -> String {
        var words: [String] = []
        let spoken = utterance.lowercased()
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "\u{2019}", with: "")
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        for word in spoken.map(String.init) where !filler.contains(word) && word != words.last {
            words.append(word)
        }
        return words.joined(separator: " ")
    }
}
