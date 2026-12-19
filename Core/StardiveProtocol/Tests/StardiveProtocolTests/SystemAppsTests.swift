import XCTest
@testable import StardiveProtocol

final class SystemAppsTests: XCTestCase {
    func testExactAliases() {
        XCTAssertEqual(SystemApps.bundleID(for: "Settings"), "com.apple.Preferences")
        XCTAssertEqual(SystemApps.bundleID(for: "Einstellungen"), "com.apple.Preferences")
        XCTAssertEqual(SystemApps.bundleID(for: "com.apple.preferences"), "com.apple.Preferences")
        XCTAssertEqual(SystemApps.bundleID(for: "the Apple Settings app"), "com.apple.Preferences")
        XCTAssertEqual(SystemApps.bundleID(for: "Safari"), "com.apple.mobilesafari")
        XCTAssertEqual(SystemApps.bundleID(for: "Fotos"), "com.apple.mobileslideshow")
        XCTAssertNil(SystemApps.bundleID(for: "Settings Plus"))
        XCTAssertNil(SystemApps.bundleID(for: "group.com.set.comp"))
    }
}
