import SwiftUI

struct DiscoveryView: View {
    @EnvironmentObject private var deps: AppDependencies
    @StateObject private var viewModel = RouletteViewModel()

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Discover")
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            deps.router = .saved
                        } label: {
                            Image(systemName: "heart")
                        }
                        .accessibilityLabel("Saved items")
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            deps.router = .profile
                        } label: {
                            Image(systemName: "person.circle")
                        }
                        .accessibilityLabel("Profile")
                    }
                }
                .sheet(isPresented: $viewModel.showDetail) {
                    if let card = viewModel.selectedCard {
                        RecommendationDetailView(card: card, sessionId: viewModel.currentSession()?.sessionId)
                    }
                }
                .alert("Choose Location", isPresented: $viewModel.showManualLocation) {
                    Button("Use Chicago, IL") {
                        Task { await viewModel.useManualLocation() }
                    }
                    Button("Cancel", role: .cancel) {
                        viewModel.state = .idle
                    }
                } message: {
                    Text("Location access was denied. You can still discover activities by choosing a city.")
                }
                .onAppear {
                    viewModel.configure(
                        api: deps.discoveryAPI,
                        locationService: deps.locationService,
                        analytics: deps.analyticsService,
                        authToken: { deps.authService.authToken }
                    )
                }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle:
            idleView
        case .requestingLocation, .loadingCandidates:
            loadingView
        case .animating(let session):
            resultsView(session: session, animating: true)
        case .showingResults(let session):
            resultsView(session: session, animating: false)
        case .empty(let message):
            EmptyStateView(
                title: "Nothing nearby",
                message: message,
                actionTitle: "Try again"
            ) {
                Task { await viewModel.findThingsNearMe() }
            }
        case .error(let message):
            EmptyStateView(
                title: "Something went wrong",
                message: message,
                actionTitle: "Retry"
            ) {
                Task { await viewModel.findThingsNearMe() }
            }
        }
    }

    private var idleView: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "location.magnifyingglass")
                .font(.system(size: 64))
                .foregroundStyle(AppColors.accent)
            Text("Ready to explore?")
                .font(.title2.weight(.semibold))
            Text("We'll find three fresh nearby options based on your preferences.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Spacer()
            VStack(spacing: 12) {
                Button("Find things near me") {
                    Task { await viewModel.findThingsNearMe() }
                }
                .buttonStyle(PrimaryButtonStyle())

                #if DEBUG
                Button("Preview roulette animation") {
                    viewModel.playDemoRoulette()
                }
                .buttonStyle(SecondaryButtonStyle())

                Text("Demo mode uses local test data — no server or location required.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                #endif
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
        }
        .background(AppColors.background)
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
            Text(viewModel.state == .requestingLocation ? "Getting your location…" : "Finding activities…")
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.background)
    }

    private func resultsView(session: RecommendationSession, animating: Bool) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                if animating {
                    HStack {
                        Button("Skip animation") {
                            viewModel.skipAnimation()
                        }
                        .font(.subheadline)

                        Spacer()

                        Button("Reveal now") {
                            viewModel.revealNow()
                        }
                        .font(.subheadline.weight(.semibold))
                    }
                    .padding(.horizontal)
                }

                ForEach(session.lanes) { lane in
                    RouletteLaneView(
                        lane: lane,
                        motionPreference: viewModel.motionPreference,
                        isAnimating: animating,
                        isSaved: viewModel.savedItemIds.contains(lane.selectedItem.id),
                        onAnimationComplete: { viewModel.laneAnimationComplete() },
                        onLike: { Task { await viewModel.toggleSave(lane.selectedItem) } },
                        onRefresh: { Task { await viewModel.refreshLane(lane.lane) } },
                        onDetails: { viewModel.openDetails(lane.selectedItem) },
                        onNotInterested: { Task { await viewModel.notInterested(lane.selectedItem) } }
                    )
                }

                Button("Discover again") {
                    Task { await viewModel.findThingsNearMe() }
                }
                .buttonStyle(SecondaryButtonStyle())
                .padding(.horizontal)

                #if DEBUG
                Button("Replay animation") {
                    viewModel.replayDemoAnimation()
                }
                .buttonStyle(SecondaryButtonStyle())
                .padding(.horizontal)
                #endif
            }
            .padding(.vertical)
        }
        .background(AppColors.background)
    }
}
