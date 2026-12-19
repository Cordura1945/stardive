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

    func testACommandInsideALongerInstructionIsNotLocal() {
        for utterance in ["stop the timer", "cancel my alarm for tomorrow", "scroll down and tap Save", "go home and open Maps",
                          "open the Home app", "don't stop", "go back", "back", "please", ""] {
            XCTAssertNil(LocalCommand(utterance: utterance), utterance)
        }
    }
}
