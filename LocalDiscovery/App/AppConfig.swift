import Foundation

enum AppConfig {
    /// Backend base URL — override in scheme environment for staging/production.
    static var apiBaseURL: URL {
        if let override = ProcessInfo.processInfo.environment["DISCOVERY_API_URL"],
           let url = URL(string: override) {
            return url
        }
        // Trailing slash required so relative paths resolve under /v1/
        return URL(string: "http://127.0.0.1:3000/v1/")!
    }

    static var shareBaseURL: URL {
        URL(string: "http://127.0.0.1:3000")!
    }
}
