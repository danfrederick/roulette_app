import Foundation
import Combine

@MainActor
final class AppDependencies: ObservableObject {
    let authService: AuthService
    let locationService: LocationService
    let discoveryAPI: DiscoveryAPIClient
    let calendarService: CalendarService
    let mapsService: MapsService
    let analyticsService: AnalyticsService

    @Published var router: AppRoute = .launch
    @Published var hasCompletedOnboarding: Bool

    init(
        authService: AuthService? = nil,
        locationService: LocationService? = nil,
        discoveryAPI: DiscoveryAPIClient? = nil,
        calendarService: CalendarService? = nil,
        mapsService: MapsService? = nil,
        analyticsService: AnalyticsService? = nil
    ) {
        self.authService = authService ?? AuthService()
        self.locationService = locationService ?? LocationService()
        self.discoveryAPI = discoveryAPI ?? DiscoveryAPIClient()
        self.calendarService = calendarService ?? CalendarService()
        self.mapsService = mapsService ?? MapsService()
        self.analyticsService = analyticsService ?? AnalyticsService()

        let auth = self.authService
        self.discoveryAPI.authTokenProvider = { auth.authToken }

        hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "onboarding_completed")
        restoreSession()
    }

    func restoreSession() {
        if authService.isAuthenticated {
            router = hasCompletedOnboarding ? .discovery : .onboarding
        } else {
            router = .launch
        }
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
        UserDefaults.standard.set(true, forKey: "onboarding_completed")
        router = .discovery
        analyticsService.track("onboarding_completed")
    }

    func signOut() {
        authService.signOut()
        router = .launch
    }
}

enum AppRoute {
    case launch
    case onboarding
    case discovery
    case saved
    case profile
}
