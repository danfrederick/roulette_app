import Testing
@testable import LocalDiscovery

struct DiscoveryModelsTests {

    @Test func interestTagsHaveLabels() {
        for tag in InterestTag.allCases {
            #expect(!tag.label.isEmpty)
            #expect(!tag.icon.isEmpty)
        }
    }

    @Test func vibeTagsHaveLabels() {
        for tag in VibeTag.allCases {
            #expect(!tag.label.isEmpty)
        }
    }

    @Test func feedbackActionRawValuesMatchAPI() {
        #expect(FeedbackAction.saved.rawValue == "saved")
        #expect(FeedbackAction.notInterested.rawValue == "not_interested")
        #expect(FeedbackAction.openedMaps.rawValue == "opened_maps")
    }
}

struct DiscoveryStateTests {

    @Test func idleStatesAreEqual() {
        #expect(DiscoveryState.idle == DiscoveryState.idle)
        #expect(DiscoveryState.loadingCandidates == DiscoveryState.loadingCandidates)
    }

    @Test func emptyStatesCompareMessages() {
        #expect(DiscoveryState.empty("a") == DiscoveryState.empty("a"))
        #expect(DiscoveryState.empty("a") != DiscoveryState.empty("b"))
    }
}
