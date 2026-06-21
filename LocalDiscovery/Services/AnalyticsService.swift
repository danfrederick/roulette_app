import Foundation

final class AnalyticsService {
    func track(_ event: String, properties: [String: String] = [:]) {
        #if DEBUG
        print("[Analytics] \(event) \(properties)")
        #endif
    }
}
