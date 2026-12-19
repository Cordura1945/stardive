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
enum LocalCommand: Equatable {
    /// Halt the current task and any countdown.
    case stop
    /// Press Home.
    case home
    /// Reveal content further down the page.
    case scrollDown
    /// Reveal content further up the page.
    case scrollUp

    case openApp(String)

    init?(utterance: String, allowAppLaunch: Bool = false) {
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
            guard allowAppLaunch, let id = SystemApps.requestedApp(in: command) else { return nil }
            self = .openApp(id)
        }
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
