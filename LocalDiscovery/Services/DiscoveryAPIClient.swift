import Foundation

enum DiscoveryAPIError: LocalizedError {
    case invalidURL
    case networkError(Error)
    case serverError(Int, String)
    case decodingError(Error)
    case noResults

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid server URL"
        case .networkError(let err): return err.localizedDescription
        case .serverError(_, let msg): return msg
        case .decodingError: return "Could not read server response"
        case .noResults: return "No activities found nearby"
        }
    }
}

final class DiscoveryAPIClient {
    var baseURL: URL
    var authTokenProvider: () -> String?

    init(
        baseURL: URL = AppConfig.apiBaseURL,
        authTokenProvider: @escaping () -> String? = { nil }
    ) {
        self.baseURL = baseURL
        self.authTokenProvider = authTokenProvider
    }

    func createSession(
        latitude: Double,
        longitude: Double,
        timeWindow: String = "tonight",
        radiusMeters: Int = 8000
    ) async throws -> RecommendationSession {
        let body = CreateSessionRequest(
            location: LocationInput(latitude: latitude, longitude: longitude, precision: "approximate"),
            timeWindow: timeWindow,
            radiusMeters: radiusMeters,
            refreshMode: "all"
        )
        return try await post("discovery/sessions", body: body)
    }

    func refreshLane(sessionId: String, laneId: String) async throws -> RecommendationSession {
        try await post("discovery/sessions/\(sessionId)/lanes/\(laneId)/refresh", body: EmptyBody())
    }

    func fetchItemDetails(itemId: String) async throws -> DiscoveryItem {
        try await get("discovery/items/\(itemId)")
    }

    func submitFeedback(sessionId: String?, itemId: String, action: FeedbackAction, surface: String = "main_card") async throws {
        let body = FeedbackRequest(sessionId: sessionId, itemId: itemId, action: action.rawValue, sourceSurface: surface)
        let _: OKResponse = try await post("discovery/feedback", body: body)
    }

    func fetchProfile() async throws -> UserProfile {
        try await get("profile")
    }

    func updateProfile(_ profile: UserProfile) async throws -> UserProfile {
        try await put("profile", body: profile)
    }

    func fetchSavedItems() async throws -> [DiscoveryItem] {
        let response: SavedItemsResponse = try await get("saved")
        return response.items
    }

    func createShareLink(itemId: String) async throws -> ShareResponse {
        try await post("discovery/items/\(itemId)/share", body: EmptyBody())
    }

    func deleteAccount() async throws {
        let _: OKResponse = try await delete("account")
    }

    // MARK: - HTTP helpers

    private struct EmptyBody: Encodable {}
    private struct OKResponse: Decodable { let ok: Bool? }

    private func get<T: Decodable>(_ path: String) async throws -> T {
        let request = try buildRequest(path: path, method: "GET")
        return try await execute(request)
    }

    private func post<T: Decodable, B: Encodable>(_ path: String, body: B) async throws -> T {
        var request = try buildRequest(path: path, method: "POST")
        request.httpBody = try JSONEncoder().encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return try await execute(request)
    }

    private func put<T: Decodable, B: Encodable>(_ path: String, body: B) async throws -> T {
        var request = try buildRequest(path: path, method: "PUT")
        request.httpBody = try JSONEncoder().encode(body)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return try await execute(request)
    }

    private func delete<T: Decodable>(_ path: String) async throws -> T {
        let request = try buildRequest(path: path, method: "DELETE")
        return try await execute(request)
    }

    private func buildRequest(path: String, method: String) throws -> URLRequest {
        // Paths must be relative (no leading slash) so they append under baseURL's /v1/ prefix.
        let relativePath = path.hasPrefix("/") ? String(path.dropFirst()) : path
        let base = baseURL.absoluteString.hasSuffix("/")
            ? baseURL
            : URL(string: baseURL.absoluteString + "/")!
        guard let url = URL(string: relativePath, relativeTo: base) else {
            throw DiscoveryAPIError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        if let token = authTokenProvider() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    private func execute<T: Decodable>(_ request: URLRequest) async throws -> T {
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw DiscoveryAPIError.networkError(URLError(.badServerResponse))
            }

            if http.statusCode == 404 {
                if let errBody = try? JSONDecoder().decode(ErrorBody.self, from: data),
                   errBody.error == "NO_RESULTS" {
                    throw DiscoveryAPIError.noResults
                }
            }

            guard (200...299).contains(http.statusCode) else {
                let message = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.message
                    ?? "Request failed (\(http.statusCode))"
                throw DiscoveryAPIError.serverError(http.statusCode, message)
            }

            do {
                return try JSONDecoder().decode(T.self, from: data)
            } catch {
                throw DiscoveryAPIError.decodingError(error)
            }
        } catch let err as DiscoveryAPIError {
            throw err
        } catch {
            throw DiscoveryAPIError.networkError(error)
        }
    }

    private struct ErrorBody: Decodable {
        let error: String?
        let message: String?
    }
}
