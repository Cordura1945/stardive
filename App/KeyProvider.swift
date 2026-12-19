import Foundation

enum KeyProvider: String, CaseIterable {
    case openRouter = "OpenRouter"
    case soniox = "Soniox"
    case venice = "Venice"

    var account: SecretStore.Name {
        switch self {
        case .openRouter: .openrouter
        case .soniox: .soniox
        case .venice: .venice
        }
    }

    var dashboard: URL {
        switch self {
        case .openRouter: URL(string: "https://openrouter.ai/settings/keys")!
        case .soniox: URL(string: "https://console.soniox.com/")!
        case .venice: URL(string: "https://venice.ai/settings/api")!
        }
    }

    static func cleaned(_ input: String) -> String? {
        let value = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, value.utf8.allSatisfy({ (33...126).contains($0) }) else { return nil }
        return value
    }

    func request(key: String) -> URLRequest {
        let endpoint: String
        switch self {
        case .openRouter: endpoint = "https://openrouter.ai/api/v1/key"
        case .soniox: endpoint = "https://api.soniox.com/v1/models"
        case .venice: endpoint = "https://api.venice.ai/api/v1/api_keys/rate_limits"
        }
        var request = URLRequest(url: URL(string: endpoint)!, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        return request
    }

    enum Check: Equatable {
        case accepted, rejected, limited, unavailable, offline

        var message: String {
            switch self {
            case .accepted: "Connection successful. Key accepted."
            case .rejected: "Access denied. Check the key and its permissions."
            case .limited: "Too many requests. Try again later."
            case .unavailable: "Couldn’t verify this key. Try again later."
            case .offline: "Couldn’t connect. Check your internet connection."
            }
        }
    }

    func result(status: Int, data: Data) -> Check {
        switch status {
        case 401, 403: return .rejected
        case 429: return .limited
        case 200:
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            if self == .venice {
                guard let permitted = (json?["data"] as? [String: Any])?["accessPermitted"] as? Bool else { return .unavailable }
                return permitted ? .accepted : .rejected
            }
            let valid = self == .openRouter ? json?["data"] is [String: Any] : json?["models"] is [[String: Any]]
            return valid ? .accepted : .unavailable
        default: return .unavailable
        }
    }

    func check(key: String) async -> Check {
        let session = URLSession(configuration: .ephemeral)
        defer { session.invalidateAndCancel() }
        do {
            let (data, response) = try await session.data(for: request(key: key), delegate: NoRedirects())
            guard let http = response as? HTTPURLResponse else { return .unavailable }
            return result(status: http.statusCode, data: data)
        } catch {
            return .offline
        }
    }
}

final class NoRedirects: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest) async -> URLRequest? {
        nil
    }
}
