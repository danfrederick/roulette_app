import Foundation
import AuthenticationServices

@MainActor
final class AuthService: ObservableObject {
    @Published private(set) var isAuthenticated = false
    @Published private(set) var userId: String?
    @Published private(set) var displayName: String?
    @Published var lastErrorMessage: String?

    private let userIdKey = "auth_user_id"
    private let displayNameKey = "auth_display_name"

    init() {
        userId = UserDefaults.standard.string(forKey: userIdKey)
        displayName = UserDefaults.standard.string(forKey: displayNameKey)
        isAuthenticated = userId != nil
    }

    var authToken: String? {
        guard let userId else { return nil }
        return userId
    }

    @discardableResult
    func handleSignInResult(_ result: Result<ASAuthorization, Error>) -> Bool {
        lastErrorMessage = nil

        switch result {
        case .success(let auth):
            guard let credential = auth.credential as? ASAuthorizationAppleIDCredential else {
                lastErrorMessage = "Apple sign-in did not return a valid credential."
                return false
            }
            let id = "user_\(credential.user)"
            userId = id
            displayName = credential.fullName?.givenName ?? "Explorer"
            isAuthenticated = true
            UserDefaults.standard.set(id, forKey: userIdKey)
            UserDefaults.standard.set(displayName, forKey: displayNameKey)
            return true

        case .failure(let error):
            lastErrorMessage = friendlyAuthErrorMessage(error)
            return false
        }
    }

    private func friendlyAuthErrorMessage(_ error: Error) -> String {
        if let authError = error as? ASAuthorizationError {
            switch authError.code {
            case .canceled:
                return "Sign in was canceled."
            case .failed:
                return "Apple sign-in failed. In Xcode, set your Development Team and enable the Sign in with Apple capability for this app."
            case .invalidResponse:
                return "Apple returned an invalid response. Try again, or use Continue as Guest."
            case .notHandled:
                return "Sign in with Apple is not configured for this app. Add your Apple Developer Team in Xcode under Signing & Capabilities."
            case .unknown:
                fallthrough
            @unknown default:
                return "Sign in with Apple could not complete. Confirm you are signed into an Apple ID on this device and that the app has Sign in with Apple enabled in your developer account."
            }
        }

        return error.localizedDescription
    }

    func continueAsGuest() {
        let id = "guest_\(UUID().uuidString.prefix(8))"
        userId = id
        displayName = "Guest"
        isAuthenticated = true
        UserDefaults.standard.set(id, forKey: userIdKey)
        UserDefaults.standard.set(displayName, forKey: displayNameKey)
    }

    func signOut() {
        userId = nil
        displayName = nil
        isAuthenticated = false
        UserDefaults.standard.removeObject(forKey: userIdKey)
        UserDefaults.standard.removeObject(forKey: displayNameKey)
    }

    func requestAccountDeletion() async throws {
        signOut()
        UserDefaults.standard.removeObject(forKey: "onboarding_completed")
    }
}
