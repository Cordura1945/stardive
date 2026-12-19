import XCTest
@testable import AgentLoop

final class LocalCommandTests: XCTestCase {
    func testStopCommands() {
        for utterance in ["stop", "Stop.", "STOP!", "cancel", "Cancel that", "never mind", "Nevermind.", "stop it", "Okay, stop please", "stop stop stop"] {
            XCTAssertEqual(LocalCommand(utterance: utterance), .stop, utterance)
        }
    }

    func testNavigationCommands() {
        XCTAssertEqual(LocalCommand(utterance: "Go home."), .home)
        XCTAssertEqual(LocalCommand(utterance: "home"), .home)
        XCTAssertEqual(LocalCommand(utterance: "Please go home now"), .home)
        XCTAssertEqual(LocalCommand(utterance: "Scroll down."), .scrollDown)
        XCTAssertEqual(LocalCommand(utterance: "scroll up, please"), .scrollUp)
    }

    func testGermanCommandsAndExactLocalAppLaunches() {
        XCTAssertEqual(LocalCommand(utterance: "Bitte scrolle nach unten"), .scrollDown)
        XCTAssertEqual(LocalCommand(utterance: "Abbrechen"), .stop)
        for command in ["Open Settings", "Open the Apple Settings app", "Öffne die Einstellungen", "Starte Einstellungen"] {
            XCTAssertEqual(LocalCommand(utterance: command, allowAppLaunch: true), .openApp("com.apple.Preferences"), command)
        }
        XCTAssertEqual(LocalCommand(utterance: "Öffne den Rechner", allowAppLaunch: true), .openApp("com.apple.calculator"))
        XCTAssertEqual(LocalCommand(utterance: "Öffne Rechner", allowAppLaunch: true), .openApp("com.apple.calculator"))
        for command in ["Open Settings and go to Bluetooth", "Öffne Safari und suche Berlin", "Öffne Home", "Don't open Safari"] {
            XCTAssertNil(LocalCommand(utterance: command, allowAppLaunch: true), command)
        }
    }

    func testWebSearchPreservesQueryAndLeavesChainsToTheModel() {
        for (utterance, query) in [
            ("Suche nach dem Wetter in Berlin", "dem Wetter in Berlin"),
            ("Google Wetter Berlin", "Wetter Berlin"),
            ("Bitte, suche im Internet nach C++ & München", "C++ & München"),
            ("Search the web for Berlin weather", "Berlin weather")
        ] {
            XCTAssertEqual(LocalCommand(utterance: utterance, allowWebSearch: true), .webSearch(query))
            XCTAssertNil(LocalCommand(utterance: utterance), "feature is opt-in")
        }
        for utterance in ["Google", "Suche nach", "Öffne Safari und suche nach Berlin",
                          "Suche nach Berlin und öffne das erste Ergebnis",
                          "Suche nach Florian in Kontakten", "Search for photos in this app", "Suche nach meiner IBAN",
                          "Google Berlin then tap the first result"] {
            XCTAssertNil(LocalCommand(utterance: utterance, allowAppLaunch: true, allowWebSearch: true), utterance)
        }
    }

    func testFastModeSkipsSpeculativeReadsBeforeLocalLaunch() async {
        let h = Harness { config in
            config.localAppCommands = true
            config.speculativeGlances = false
        }
        await h.hear("Öffne")
        await h.hear("Öffne Safari")
        await h.say("Öffne Safari")
        await h.backToListening()
        XCTAssertEqual(h.phone.looks.count, 0)
        XCTAssertEqual(h.phone.performed.values, [.open(app: "com.apple.mobilesafari")])
        XCTAssertEqual(h.model.requests.count, 0)
    }

    func testDirectWebSearchNeverReadsTheScreenOrAsksTheModel() async {
        let h = Harness { config in
            config.localWebSearches = true
            config.speculativeGlances = false
        }
        await h.hear("Suche")
        await h.say("Suche nach dem Wetter in Berlin")
        await h.backToListening()
        XCTAssertEqual(h.phone.webSearches.values, ["dem Wetter in Berlin"])
        XCTAssertEqual(h.phone.looks.count, 0)
        XCTAssertEqual(h.phone.performed.count, 0)
        XCTAssertEqual(h.model.requests.count, 0)
    }

    func testACommandInsideALongerInstructionIsNotLocal() {
        for utterance in ["stop the timer", "cancel my alarm for tomorrow", "scroll down and tap Save", "go home and open Maps",
                          "open the Home app", "don't stop", "go back", "back", "please", ""] {
            XCTAssertNil(LocalCommand(utterance: utterance), utterance)
        }
    }
}
