import SwiftUI

@MainActor
final class RouletteViewModel: ObservableObject {
    @Published var state: DiscoveryState = .idle
    @Published var savedItemIds: Set<String> = []
    @Published var selectedCard: DisplayCard?
    @Published var showDetail = false
    @Published var showManualLocation = false
    @Published var manualCity = "Chicago, IL"

    private var session: RecommendationSession?
    private var completedLanes = 0
    private var api: DiscoveryAPIClient
    private var locationService: LocationService
    private var analytics: AnalyticsService

    var motionPreference: RouletteMotionPreference {
        if UIAccessibility.isReduceMotionEnabled {
            return .reduced
        }
        return .standard
    }

    init() {
        self.api = DiscoveryAPIClient()
        self.locationService = LocationService()
        self.analytics = AnalyticsService()
    }

    func configure(
        api: DiscoveryAPIClient,
        locationService: LocationService,
        analytics: AnalyticsService,
        authToken: @escaping () -> String?
    ) {
        self.api = api
        self.locationService = locationService
        self.analytics = analytics
        self.api.authTokenProvider = authToken
    }

    func findThingsNearMe() async {
        state = .requestingLocation
        analytics.track("location_permission_prompted")

        if locationService.authorizationStatus == .notDetermined {
            locationService.requestWhenInUseAuthorization()
        }

        if locationService.authorizationStatus == .denied || locationService.authorizationStatus == .restricted {
            showManualLocation = true
            return
        }

        locationService.requestCurrentLocation()

        // Brief wait for location update
        try? await Task.sleep(nanoseconds: 500_000_000)

        guard let coord = locationService.currentCoordinate else {
            showManualLocation = true
            analytics.track("location_manual_entry_used")
            return
        }

        analytics.track("location_permission_granted")
        await loadSession(lat: coord.latitude, lng: coord.longitude)
    }

    func useManualLocation() async {
        locationService.useChicagoDefault()
        showManualLocation = false
        analytics.track("location_manual_entry_used")
        await loadSession(lat: 41.8819, lng: -87.6278)
    }

    private func loadSession(lat: Double, lng: Double) async {
        state = .loadingCandidates
        analytics.track("discovery_session_requested")

        do {
            let result = try await api.createSession(latitude: lat, longitude: lng)
            session = result
            completedLanes = 0
            analytics.track("discovery_session_completed")
            state = .animating(result)
        } catch DiscoveryAPIError.noResults {
            state = .empty("No activities found nearby. Try a larger radius or different time.")
        } catch {
            state = .error(error.localizedDescription)
        }
    }

    func skipAnimation() {
        guard case .animating(let session) = state else { return }
        analytics.track("roulette_skipped")
        state = .showingResults(session)
    }

    func revealNow() {
        skipAnimation()
        analytics.track("roulette_revealed")
    }

    func laneAnimationComplete() {
        completedLanes += 1
        if completedLanes >= 3, case .animating(let session) = state {
            state = .showingResults(session)
        }
    }

    func refreshLane(_ laneId: String) async {
        guard let session else { return }
        do {
            let updated = try await api.refreshLane(sessionId: session.sessionId, laneId: laneId)
            self.session = updated
            state = .showingResults(updated)
            analytics.track("card_refreshed", properties: ["lane": laneId])
        } catch {
            state = .error(error.localizedDescription)
        }
    }

    func toggleSave(_ card: DisplayCard) async {
        let action: FeedbackAction = savedItemIds.contains(card.id) ? .liked : .saved
        if savedItemIds.contains(card.id) {
            savedItemIds.remove(card.id)
        } else {
            savedItemIds.insert(card.id)
        }
        try? await api.submitFeedback(sessionId: session?.sessionId, itemId: card.id, action: action)
        analytics.track("card_saved")
    }

    func notInterested(_ card: DisplayCard) async {
        try? await api.submitFeedback(sessionId: session?.sessionId, itemId: card.id, action: .notInterested)
        analytics.track("card_not_interested")
    }

    func openDetails(_ card: DisplayCard) {
        selectedCard = card
        showDetail = true
        analytics.track("card_details_opened")
        Task {
            try? await api.submitFeedback(sessionId: session?.sessionId, itemId: card.id, action: .openedDetails)
        }
    }

    func currentSession() -> RecommendationSession? {
        switch state {
        case .animating(let s), .showingResults(let s):
            return s
        default:
            return session
        }
    }

    var isAnimating: Bool {
        if case .animating = state { return true }
        return false
    }

    #if DEBUG
    /// Instantly loads demo cards and starts the roulette animation — no server or location needed.
    func playDemoRoulette() {
        completedLanes = 0
        session = MockDiscoveryData.previewSession
        analytics.track("discovery_session_requested", properties: ["mode": "demo"])
        analytics.track("discovery_session_completed", properties: ["mode": "demo"])
        state = .animating(MockDiscoveryData.previewSession)
    }

    /// Replays the spin from the results screen.
    func replayDemoAnimation() {
        guard let session = currentSession() else {
            playDemoRoulette()
            return
        }
        completedLanes = 0
        state = .animating(session)
    }
    #endif
}
