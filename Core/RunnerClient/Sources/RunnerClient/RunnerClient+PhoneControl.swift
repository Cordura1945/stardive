import Foundation
import StardiveProtocol

extension RunnerClient: PhoneControl {
    /// One RPC, with no screen read, typing or model. The OS chooses its default browser.
    public func openWebSearch(query: String) async throws {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "www.google.com"
        components.path = "/search"
        components.queryItems = [URLQueryItem(name: "q", value: query)]
        // A literal plus must not be interpreted by the search engine as a space.
        components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        guard let url = components.url else { throw URLError(.badURL) }
        _ = try await call("open_url", ["url": .string(url.absoluteString)])
    }

    /// Reads the screen: the visible element tree (`page_source{visible_only: true}`) and, when
    /// `includeImage` is true, a JPEG at one pixel per point fetched at the same time. Elements are
    /// chosen, labelled and numbered as `ElementList` describes. `capturedAt` is when the requests
    /// were sent.
    public func observe(includeImage: Bool) async throws -> Observation {
        let sentAt = Date()
        async let page = call("page_source", ["visible_only": true])
        let image = includeImage ? try await screenshot() : nil
        var tree = try await page
        // After a long feed, iCTRL can suppress the whole tree for a minute, even
        // after navigating away. A cap above 200 opts out; bound depth instead.
        if tree["tree_growth"]?.boolValue == true, tree["source"]?.stringValue == "",
           let app = tree["bundle_id"]?.stringValue, !app.isEmpty {
            try Task.checkCancellation()
            let controls = try await call("page_source", ["visible_only": true, "max_children": 201, "max_depth": 18])
            guard controls["bundle_id"]?.stringValue == app else {
                throw RunnerError.invalidResponse("The app changed while reading controls.")
            }
            tree = controls
        }
        guard let source = tree["source"]?.stringValue else {
            throw RunnerError.invalidResponse("page_source returned no tree text")
        }
        let nodes = PageSource.parse(source)
        let screen = try await screen(root: nodes.first { $0.kind == "Application" })
        // iCTRL uses the same cached dimensions to resize screenshots and validate taps.
        // After rotation those can disagree with the live accessibility tree.
        if let width = image?.width, let height = image?.height,
           width != screen.width || height != screen.height {
            throw RunnerError.invalidResponse("Screen and runner dimensions disagree. Return to the previous orientation or restart iCTRL.")
        }
        return Observation(
            jpeg: image?.jpeg, width: screen.width, height: screen.height,
            elements: ElementList.elements(from: nodes, screen: screen),
            appBundleID: tree["bundle_id"]?.stringValue ?? "",
            keyboardVisible: tree["keyboard"]?["visible"]?.boolValue ?? nodes.contains { $0.kind == "Keyboard" },
            capturedAt: sentAt)
    }

    /// Sends one action and returns as soon as the runner has performed it. Every gesture passes
    /// `settle: false`: the agent loop decides when the screen has settled.
    ///
    /// - `tap(element:)` taps the centre of that element's listed (on-screen) frame in `observation`.
    /// - `enter` sends the focused field's Return, Search or Send key through `type`'s `submit`.
    /// - `swipe` up and down page through content, as the runner advises (`page`, a precise
    ///   screenful with no momentum); up means the finger moves up, so it reveals what is below.
    ///   Left and right swipe across the middle of the screen, over 60% of its width.
    /// - `open(app:)` uses known system-app IDs directly; other names must match exactly.
    ///   A locked phone opens no app: then this throws `phoneLocked`.
    /// - `wait` sleeps here without calling the runner, for at most a day; NaN or a negative number
    ///   of seconds returns at once.
    ///
    /// - Throws: `RunnerError.unknownElement` for a number `observation` does not list,
    ///   `RunnerError.phoneLocked` for `open` on a locked phone, and `RunnerError.notAPhoneAction`
    ///   for `confirm`, `say` and `done`.
    public func perform(_ action: Action, decidedFrom observation: Observation) async throws {
        switch action {
        case .tap, .tapPoint:
            try await tap([try point(of: action, in: observation)])
        case .type(let text):
            // The optional append warning needs a full accessibility query that can hang the composer.
            _ = try await call("type", ["text": .string(text), "check_existing": false, "settle": false])
        case .enter:
            _ = try await call("type", ["text": "", "submit": true, "settle": false])
        case .swipe(let direction):
            try await swipe(direction, width: observation.width, height: observation.height)
        case .home:
            _ = try await call("home")
        case .open(let app):
            if let id = SystemApps.bundleID(for: app) {
                try await launch(id)
            } else if let id = try await bundleID(forApp: app) {
                try await launch(id)
            } else if app.range(of: #"^[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+$"#, options: .regularExpression) != nil,
                      !app.lowercased().hasPrefix("group.") {
                try await launch(app)
            } else {
                throw RunnerError.invalidResponse("No exact app match for '\(app)'. Try its full name or find it on the Home Screen.")
            }
        case .wait(let seconds):
            try await Task.sleep(nanoseconds: Self.nanoseconds(waiting: seconds))
        case .confirm:
            throw RunnerError.notAPhoneAction("confirm")
        case .say:
            throw RunnerError.notAPhoneAction("say")
        case .done:
            throw RunnerError.notAPhoneAction("done")
        }
    }

    /// How long `wait` sleeps for `seconds` a model asked for: nothing for NaN or a negative number,
    /// and at most a day, so any value (`wait inf` included) converts to nanoseconds without trapping.
    static func nanoseconds(waiting seconds: Double) -> UInt64 {
        guard seconds > 0 else { return 0 }
        return UInt64(min(seconds, 86_400) * 1_000_000_000)
    }

    private func screenshot() async throws -> (jpeg: Data, width: Double?, height: Double?) {
        let shot = try await call("screenshot", ["format": "jpeg", "scale": 1, "quality": 0.5])
        guard let encoded = shot["data"]?.stringValue, let jpeg = Data(base64Encoded: encoded) else {
            throw RunnerError.invalidResponse("screenshot returned no base64 image data")
        }
        return (jpeg, shot["point_width"]?.doubleValue, shot["point_height"]?.doubleValue)
    }

    /// Sends all the taps in one `tap_points` call, in order.
    ///
    /// - Throws: `RunnerError.unknownElement` for a number `observation` does not list and
    ///   `RunnerError.notAPhoneAction` for anything that is not a tap, before any tap is sent.
    public func perform(taps: [Action], decidedFrom observation: Observation) async throws {
        try await tap(try taps.map { try point(of: $0, in: observation) })
    }

    /// Where a tap lands: the centre of the element's listed (on-screen) frame, or the point given.
    private func point(of action: Action, in observation: Observation) throws -> (x: Double, y: Double) {
        switch action {
        case .tap(let index):
            guard let element = observation.element(index) else {
                throw RunnerError.unknownElement(index, listed: observation.elements.count)
            }
            return (element.centerX, element.centerY)
        case .tapPoint(let x, let y):
            return (x, y)
        default:
            throw RunnerError.notAPhoneAction("\(action) among taps")
        }
    }

    /// Taps the points in order. `tap_points` is Stardive's addition to the runner: bare touches
    /// in one request, with none of the screen reads its `tap` makes around every touch (what is
    /// under the point, system alerts, the app in front), which cost more than the touch. This
    /// client reads the screen itself before and after. A runner without it gets `tap` calls.
    private func tap(_ points: [(x: Double, y: Double)]) async throws {
        guard !points.isEmpty else { return }
        if !lacksTapPoints {
            do {
                _ = try await call("tap_points", ["points": .array(points.map { .array([.number($0.x), .number($0.y)]) })])
                return
            } catch RunnerError.rpc(code: Self.methodNotFound, message: _) {
                lacksTapPoints = true
            }
        }
        for point in points {
            _ = try await call("tap", ["x": .number(point.x), "y": .number(point.y), "settle": false])
        }
    }

    /// JSON-RPC's code for a method the server does not have.
    private static let methodNotFound = -32601

    private func swipe(_ direction: SwipeDirection, width: Double, height: Double) async throws {
        switch direction {
        case .up:
            _ = try await call("page", ["direction": "down", "settle": false])
        case .down:
            _ = try await call("page", ["direction": "up", "settle": false])
        case .left, .right:
            let startX = direction == .left ? width * 0.8 : width * 0.2
            _ = try await call("swipe", ["direction": .string(direction.rawValue), "x": .number(startX),
                                         "y": .number(height / 2), "distance": .number(width * 0.6),
                                         "settle": false])
        }
    }

    /// Opens the app. The runner reports a refused open as a wrong or missing bundle id, which is
    /// also what it says on a locked phone; so after a refusal this asks `is_locked`, and throws
    /// `phoneLocked` when it is. Any other failure, or a failed check, is passed on as it came.
    private func launch(_ bundleID: String) async throws {
        do {
            _ = try await call("launch_app", ["bundle_id": .string(bundleID)])
        } catch let refusal as RunnerError {
            guard case .rpc = refusal else { throw refusal }
            guard (try? await call("is_locked"))?["locked"]?.boolValue == true else { throw refusal }
            throw RunnerError.phoneLocked
        }
    }

    /// The bundle id `resolve_app` finds for an app name, or nil when the lookup finds nothing or
    /// fails on the phone (for example an App Store search that timed out).
    private func bundleID(forApp name: String) async throws -> String? {
        let resolved: [String: JSONValue]
        do {
            resolved = try await call("resolve_app", ["text": .string(name)])
        } catch RunnerError.rpc {
            return nil
        }
        let apps = resolved["apps"]?.arrayValue ?? []
        let exact = apps.first { $0["name"]?.stringValue?.caseInsensitiveCompare(name) == .orderedSame }
        guard let bundleID = exact?["bundle_id"]?.stringValue, !bundleID.isEmpty,
              !bundleID.lowercased().hasPrefix("group.") else { return nil }
        return bundleID
    }
}
