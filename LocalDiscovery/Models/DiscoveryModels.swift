import Foundation

struct DiscoveryItem: Codable, Identifiable, Hashable {
    let id: String
    let source: String
    let sourceUrl: String
    let type: String
    let title: String
    let description: String
    let categories: [String]
    let vibes: [String]
    let imageUrl: String?
    let startAt: String?
    let endAt: String?
    let timezone: String?
    let priceMin: Double?
    let priceMax: Double?
    let currency: String
    let venueName: String?
    let address: String
    let latitude: Double
    let longitude: Double
    let accessibility: [String]
    let ageRestriction: String?
    let bookingUrl: String?
    let lastVerifiedAt: String
    var isPossiblyStale: Bool?
}

struct GroundedExplanation: Codable, Hashable {
    let headline: String
    let reasons: [String]
    let confidence: String
}

struct DisplayCard: Codable, Identifiable, Hashable {
    let id: String
    let source: String
    let sourceUrl: String
    let type: String
    let title: String
    let description: String
    let categories: [String]
    let vibes: [String]
    let imageUrl: String?
    let startAt: String?
    let endAt: String?
    let timezone: String?
    let priceMin: Double?
    let priceMax: Double?
    let currency: String
    let venueName: String?
    let address: String
    let latitude: Double
    let longitude: Double
    let accessibility: [String]
    let ageRestriction: String?
    let bookingUrl: String?
    let lastVerifiedAt: String
    let explanation: GroundedExplanation
    let distanceMeters: Double
    let priceLabel: String
    let timingSummary: String
    let typeBadge: String
}

struct LaneResult: Codable, Identifiable, Hashable {
    var id: String { lane }
    let lane: String
    let selectedItem: DisplayCard
    let animationCandidates: [DisplayCard]
    let replacementItemIds: [String]
}

struct RecommendationSession: Codable, Hashable {
    let sessionId: String
    let generatedAt: String
    let expiresAt: String
    let lanes: [LaneResult]
}

struct UserProfile: Codable {
    var userId: String
    var interests: [String]
    var vibes: [String]
    var budgetMin: Double
    var budgetMax: Double
    var radiusMeters: Double
    var accessibilityNeeds: [String]
    var preferredDays: [String]
}

enum DiscoveryState: Equatable {
    case idle
    case requestingLocation
    case loadingCandidates
    case animating(RecommendationSession)
    case showingResults(RecommendationSession)
    case empty(String)
    case error(String)

    static func == (lhs: DiscoveryState, rhs: DiscoveryState) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle), (.requestingLocation, .requestingLocation),
             (.loadingCandidates, .loadingCandidates):
            return true
        case (.animating(let a), .animating(let b)):
            return a.sessionId == b.sessionId
        case (.showingResults(let a), .showingResults(let b)):
            return a.sessionId == b.sessionId
        case (.empty(let a), .empty(let b)):
            return a == b
        case (.error(let a), .error(let b)):
            return a == b
        default:
            return false
        }
    }
}

enum RouletteMotionPreference {
    case standard
    case reduced
    case disabled
}

enum FeedbackAction: String, Codable {
    case liked
    case saved
    case notInterested = "not_interested"
    case refreshed
    case openedDetails = "opened_details"
    case openedMaps = "opened_maps"
    case addedToCalendar = "added_to_calendar"
    case shared
    case reported
}

struct LocationInput: Codable {
    let latitude: Double
    let longitude: Double
    let precision: String
}

struct CreateSessionRequest: Codable {
    let location: LocationInput
    let timeWindow: String
    let radiusMeters: Int
    let refreshMode: String
}

struct FeedbackRequest: Codable {
    let sessionId: String?
    let itemId: String
    let action: String
    let sourceSurface: String?
}

struct ShareResponse: Codable {
    let shareId: String
    let url: String
}

struct SavedItemsResponse: Codable {
    let items: [DiscoveryItem]
}

enum InterestTag: String, CaseIterable, Identifiable {
    case liveMusic = "live_music"
    case art
    case fitness
    case outdoors
    case coffee
    case museums
    case volunteering
    case food
    case classes
    case nightlife
    case familyFriendly = "family_friendly"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .liveMusic: return "Live Music"
        case .art: return "Art"
        case .fitness: return "Fitness"
        case .outdoors: return "Outdoors"
        case .coffee: return "Coffee"
        case .museums: return "Museums"
        case .volunteering: return "Volunteering"
        case .food: return "Food"
        case .classes: return "Classes"
        case .nightlife: return "Nightlife"
        case .familyFriendly: return "Family Friendly"
        }
    }

    var icon: String {
        switch self {
        case .liveMusic: return "music.note"
        case .art: return "paintpalette"
        case .fitness: return "figure.run"
        case .outdoors: return "leaf"
        case .coffee: return "cup.and.sauce.fill"
        case .museums: return "building.columns"
        case .volunteering: return "heart.fill"
        case .food: return "fork.knife"
        case .classes: return "book.fill"
        case .nightlife: return "moon.stars"
        case .familyFriendly: return "figure.2.and.child.holdinghands"
        }
    }
}

enum VibeTag: String, CaseIterable, Identifiable {
    case calm, social, lowCost = "low_cost", spontaneous, lowPressure = "low_pressure", energetic

    var id: String { rawValue }

    var label: String {
        switch self {
        case .calm: return "Calm"
        case .social: return "Social"
        case .lowCost: return "Low Cost"
        case .spontaneous: return "Spontaneous"
        case .lowPressure: return "Low Pressure"
        case .energetic: return "Energetic"
        }
    }
}
