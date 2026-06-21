import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var deps: AppDependencies
    @State private var selectedInterests: Set<String> = []
    @State private var selectedVibes: Set<String> = []
    @State private var budgetMax: Double = 50
    @State private var radiusMeters: Double = 8000
    @State private var step = 0
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ProgressView(value: Double(step + 1), total: 3)
                    .padding()

                TabView(selection: $step) {
                    interestsStep.tag(0)
                    vibesStep.tag(1)
                    preferencesStep.tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: step)

                HStack {
                    if step > 0 {
                        Button("Back") { step -= 1 }
                            .buttonStyle(SecondaryButtonStyle())
                    }

                    Button(step < 2 ? "Next" : "Start Discovering") {
                        if step < 2 {
                            step += 1
                        } else {
                            Task { await saveAndContinue() }
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(step == 0 && selectedInterests.isEmpty)
                }
                .padding()
            }
            .navigationTitle("Your Preferences")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                deps.analyticsService.track("onboarding_started")
            }
        }
    }

    private var interestsStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("What are you into?")
                    .font(AppTypography.title())
                Text("Pick at least one interest.")
                    .foregroundStyle(.secondary)

                FlowLayout(spacing: 8) {
                    ForEach(InterestTag.allCases) { tag in
                        TagChip(
                            label: tag.label,
                            isSelected: selectedInterests.contains(tag.rawValue)
                        ) {
                            toggleInterest(tag.rawValue)
                        }
                    }
                }
            }
            .padding()
        }
    }

    private var vibesStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("What's your vibe?")
                    .font(AppTypography.title())
                Text("Optional — helps us match your mood.")
                    .foregroundStyle(.secondary)

                FlowLayout(spacing: 8) {
                    ForEach(VibeTag.allCases) { tag in
                        TagChip(
                            label: tag.label,
                            isSelected: selectedVibes.contains(tag.rawValue)
                        ) {
                            toggleVibe(tag.rawValue)
                        }
                    }
                }
            }
            .padding()
        }
    }

    private var preferencesStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("A few more details")
                    .font(AppTypography.title())

                VStack(alignment: .leading) {
                    Text("Max budget per activity: $\(Int(budgetMax))")
                    Slider(value: $budgetMax, in: 0...100, step: 5)
                }

                VStack(alignment: .leading) {
                    Text("Search radius: \(Int(radiusMeters / 1609)) mi")
                    Slider(value: $radiusMeters, in: 1600...16000, step: 800)
                }
            }
            .padding()
        }
    }

    private func toggleInterest(_ id: String) {
        if selectedInterests.contains(id) {
            selectedInterests.remove(id)
        } else {
            selectedInterests.insert(id)
        }
    }

    private func toggleVibe(_ id: String) {
        if selectedVibes.contains(id) {
            selectedVibes.remove(id)
        } else {
            selectedVibes.insert(id)
        }
    }

    private func saveAndContinue() async {
        isSaving = true
        deps.discoveryAPI.authTokenProvider = { deps.authService.authToken }

        let profile = UserProfile(
            userId: deps.authService.userId ?? "",
            interests: Array(selectedInterests),
            vibes: Array(selectedVibes),
            budgetMin: 0,
            budgetMax: budgetMax,
            radiusMeters: radiusMeters,
            accessibilityNeeds: [],
            preferredDays: ["friday", "saturday", "sunday"]
        )

        _ = try? await deps.discoveryAPI.updateProfile(profile)
        deps.completeOnboarding()
        isSaving = false
    }
}

/// Simple flow layout for tag chips
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), positions)
    }
}
