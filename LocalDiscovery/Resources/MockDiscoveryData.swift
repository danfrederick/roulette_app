import Foundation

/// Offline demo data for testing roulette lanes, card UI, and animations without the server.
enum MockDiscoveryData {
    static let previewSession: RecommendationSession = {
        let now = ISO8601DateFormatter().string(from: Date())
        let expires = ISO8601DateFormatter().string(from: Date().addingTimeInterval(15 * 60))

        return RecommendationSession(
            sessionId: "demo_session_preview",
            generatedAt: now,
            expiresAt: expires,
            lanes: [
                lane(
                    role: "best_fit",
                    winner: cards[0],
                    spinSequence: [cards[0], cards[3], cards[6], cards[1], cards[4], cards[7], cards[2], cards[0]]
                ),
                lane(
                    role: "new_discovery",
                    winner: cards[5],
                    spinSequence: [cards[5], cards[8], cards[2], cards[9], cards[4], cards[1], cards[6], cards[5]]
                ),
                lane(
                    role: "easy_yes",
                    winner: cards[10],
                    spinSequence: [cards[10], cards[11], cards[3], cards[7], cards[0], cards[9], cards[4], cards[10]]
                ),
            ]
        )
    }()

    static let cards: [DisplayCard] = [
        makeCard(
            id: "demo:yoga",
            type: "event",
            typeBadge: "Event",
            title: "Sunset Yoga in Grant Park",
            venue: "Grant Park",
            categories: ["fitness", "outdoors"],
            priceLabel: "Free",
            timing: "Tonight · 0.8 mi",
            distance: 1300,
            image: "photo-1544367567-0f2fcb009e0b",
            headline: "Matches your interest in fitness and outdoors.",
            reasons: ["Matches fitness and outdoors.", "About 0.8 miles away.", "Listed cost is free."]
        ),
        makeCard(
            id: "demo:art",
            type: "place",
            typeBadge: "Place",
            title: "Art Institute — Late Hours",
            venue: "Art Institute of Chicago",
            categories: ["art", "museums"],
            priceLabel: "$$",
            timing: "Thu · 1.1 mi",
            distance: 1800,
            image: "photo-1564399579883-451a5d44ec08",
            headline: "A calm evening at a world-class museum.",
            reasons: ["Matches your interest in art.", "About 1.1 miles away.", "Fits your budget at $$."]
        ),
        makeCard(
            id: "demo:coffee",
            type: "place",
            typeBadge: "Place",
            title: "Metric Coffee — Fulton Market",
            venue: "Metric Coffee",
            categories: ["coffee", "food"],
            priceLabel: "$",
            timing: "Open now · 2.4 mi",
            distance: 3900,
            image: "photo-1495474472287-4d71bcdd2085",
            headline: "Low-key specialty coffee nearby.",
            reasons: ["Matches coffee and food.", "About 2.4 miles away.", "Fits your budget at $."]
        ),
        makeCard(
            id: "demo:comedy",
            type: "event",
            typeBadge: "Event",
            title: "Second City — Mainstage Comedy",
            venue: "The Second City",
            categories: ["live_music", "nightlife"],
            priceLabel: "$$",
            timing: "8:00 PM · 3.2 mi",
            distance: 5100,
            image: "photo-1527224857830-43a7deb8823d",
            headline: "High-energy laughs tonight.",
            reasons: ["Matches nightlife.", "About 3.2 miles away.", "Fits your budget at $$."]
        ),
        makeCard(
            id: "demo:trail",
            type: "outdoor",
            typeBadge: "Outdoor",
            title: "Lakefront Trail Walk",
            venue: "Lakefront Trail",
            categories: ["outdoors", "fitness"],
            priceLabel: "Free",
            timing: "Anytime · 1.5 mi",
            distance: 2400,
            image: "photo-1477959856237-14fbf84640fe",
            headline: "Easy scenic stroll along the lake.",
            reasons: ["Matches outdoors.", "About 1.5 miles away.", "Listed cost is free."]
        ),
        makeCard(
            id: "demo:pottery",
            type: "class",
            typeBadge: "Class",
            title: "Intro to Wheel Throwing",
            venue: "Lillstreet Art Center",
            categories: ["art", "classes"],
            priceLabel: "$55",
            timing: "Sat · 4.8 mi",
            distance: 7700,
            image: "photo-1565193566178-7a0ee508d7f6",
            headline: "Try something creative this weekend.",
            reasons: ["Matches art and classes.", "About 4.8 miles away.", "Hands-on beginner class."]
        ),
        makeCard(
            id: "demo:jazz",
            type: "event",
            typeBadge: "Event",
            title: "Live Jazz at Green Mill",
            venue: "Green Mill Cocktail Lounge",
            categories: ["live_music", "nightlife"],
            priceLabel: "$",
            timing: "9:00 PM · 5.1 mi",
            distance: 8200,
            image: "photo-1415201364774-f6f0ff35a28d",
            headline: "Historic jazz club with local musicians.",
            reasons: ["Matches live music.", "About 5.1 miles away.", "Fits your budget at $."]
        ),
        makeCard(
            id: "demo:foodhall",
            type: "place",
            typeBadge: "Place",
            title: "Time Out Market Chicago",
            venue: "Time Out Market",
            categories: ["food"],
            priceLabel: "$$",
            timing: "Open now · 2.0 mi",
            distance: 3200,
            image: "photo-1552566626-52f8b828add9",
            headline: "Sample many cuisines in one stop.",
            reasons: ["Matches food.", "About 2.0 miles away.", "Great for groups."]
        ),
        makeCard(
            id: "demo:volunteer",
            type: "volunteer",
            typeBadge: "Volunteer",
            title: "Food Bank Sorting Shift",
            venue: "Greater Chicago Food Depository",
            categories: ["volunteering"],
            priceLabel: "Free",
            timing: "Sat · 6.2 mi",
            distance: 10000,
            image: "photo-1593113598332-cd288d649433",
            headline: "Give back with a morning volunteer shift.",
            reasons: ["Matches volunteering.", "About 6.2 miles away.", "Listed cost is free."]
        ),
        makeCard(
            id: "demo:millennium",
            type: "outdoor",
            typeBadge: "Outdoor",
            title: "Millennium Park — Cloud Gate",
            venue: "Millennium Park",
            categories: ["outdoors", "art", "family_friendly"],
            priceLabel: "Free",
            timing: "Anytime · 0.5 mi",
            distance: 800,
            image: "photo-1477959856237-14fbf84640fe",
            headline: "Iconic public art, easy yes for today.",
            reasons: ["Matches outdoors and art.", "About 0.5 miles away.", "Listed cost is free."]
        ),
        makeCard(
            id: "demo:runclub",
            type: "event",
            typeBadge: "Event",
            title: "Lakeview Run Club",
            venue: "Belmont Harbor",
            categories: ["fitness", "outdoors"],
            priceLabel: "Free",
            timing: "6:30 PM · 2.8 mi",
            distance: 4500,
            image: "photo-1476480862126-209bfaa8edc8",
            headline: "Social group run, all paces welcome.",
            reasons: ["Matches fitness.", "About 2.8 miles away.", "Listed cost is free."]
        ),
        makeCard(
            id: "demo:field",
            type: "place",
            typeBadge: "Place",
            title: "Field Museum — SUE the T. rex",
            venue: "Field Museum",
            categories: ["museums", "family_friendly"],
            priceLabel: "$$",
            timing: "Tomorrow · 1.9 mi",
            distance: 3000,
            image: "photo-1555630064-aae93b496933",
            headline: "Family-friendly museum classic.",
            reasons: ["Matches museums.", "About 1.9 miles away.", "Fits your budget at $$."]
        ),
    ]

    private static func lane(role: String, winner: DisplayCard, spinSequence: [DisplayCard]) -> LaneResult {
        LaneResult(
            lane: role,
            selectedItem: winner,
            animationCandidates: spinSequence,
            replacementItemIds: cards.filter { $0.id != winner.id }.prefix(3).map(\.id)
        )
    }

    private static func makeCard(
        id: String,
        type: String,
        typeBadge: String,
        title: String,
        venue: String,
        categories: [String],
        priceLabel: String,
        timing: String,
        distance: Double,
        image: String,
        headline: String,
        reasons: [String]
    ) -> DisplayCard {
        DisplayCard(
            id: id,
            source: "demo_data",
            sourceUrl: "https://example.com/\(id)",
            type: type,
            title: title,
            description: "Demo listing for animation and UI testing. This is not a live booking.",
            categories: categories,
            vibes: ["social", "low_pressure"],
            imageUrl: "https://images.unsplash.com/\(image)?w=800",
            startAt: type == "event" || type == "class" ? "2026-06-20T18:00:00-05:00" : nil,
            endAt: type == "event" || type == "class" ? "2026-06-20T20:00:00-05:00" : nil,
            timezone: "America/Chicago",
            priceMin: priceLabel == "Free" ? 0 : 10,
            priceMax: priceLabel == "Free" ? 0 : 35,
            currency: "USD",
            venueName: venue,
            address: "Chicago, IL",
            latitude: 41.8819,
            longitude: -87.6278,
            accessibility: ["wheelchair-accessible-entrance"],
            ageRestriction: nil,
            bookingUrl: "https://example.com/\(id)",
            lastVerifiedAt: ISO8601DateFormatter().string(from: Date()),
            explanation: GroundedExplanation(headline: headline, reasons: reasons, confidence: "high"),
            distanceMeters: distance,
            priceLabel: priceLabel,
            timingSummary: timing,
            typeBadge: typeBadge
        )
    }
}
