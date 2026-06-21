import SwiftUI

#Preview("Roulette lane — spinning") {
    RouletteLaneView(
        lane: MockDiscoveryData.previewSession.lanes[0],
        motionPreference: .standard,
        isAnimating: true,
        isSaved: false,
        onAnimationComplete: {},
        onLike: {},
        onRefresh: {},
        onDetails: {},
        onNotInterested: {}
    )
    .padding()
}

#Preview("Roulette lane — final card") {
    RouletteLaneView(
        lane: MockDiscoveryData.previewSession.lanes[1],
        motionPreference: .standard,
        isAnimating: false,
        isSaved: true,
        onAnimationComplete: {},
        onLike: {},
        onRefresh: {},
        onDetails: {},
        onNotInterested: {}
    )
    .padding()
}

#Preview("All three lanes") {
    ScrollView {
        VStack(spacing: 16) {
            ForEach(MockDiscoveryData.previewSession.lanes) { lane in
                RouletteLaneView(
                    lane: lane,
                    motionPreference: .standard,
                    isAnimating: true,
                    isSaved: false,
                    onAnimationComplete: {},
                    onLike: {},
                    onRefresh: {},
                    onDetails: {},
                    onNotInterested: {}
                )
            }
        }
        .padding()
    }
}

#Preview("Recommendation card") {
    RecommendationCard(
        card: MockDiscoveryData.cards[0],
        isSaved: false,
        onLike: {},
        onRefresh: {},
        onDetails: {},
        onNotInterested: {}
    )
    .padding()
}
