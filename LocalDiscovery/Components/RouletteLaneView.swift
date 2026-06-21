import SwiftUI

struct RouletteLaneView: View {
    let lane: LaneResult
    let motionPreference: RouletteMotionPreference
    let isAnimating: Bool
    let isSaved: Bool
    var onAnimationComplete: () -> Void
    var onLike: () -> Void
    var onRefresh: () -> Void
    var onDetails: () -> Void
    var onNotInterested: () -> Void

    @State private var currentIndex = 0
    @State private var showFinal = false
    @State private var timer: Timer?

    private var laneTitle: String {
        switch lane.lane {
        case "best_fit": return "Best Fit"
        case "new_discovery": return "New Discovery"
        case "easy_yes": return "Easy Yes"
        default: return "Pick"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(laneTitle)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppColors.textSecondary)
                .textCase(.uppercase)

            if showFinal || motionPreference == .disabled {
                RecommendationCard(
                    card: lane.selectedItem,
                    isSaved: isSaved,
                    onLike: onLike,
                    onRefresh: onRefresh,
                    onDetails: onDetails,
                    onNotInterested: onNotInterested
                )
                .transition(motionPreference == .reduced ? .opacity : .scale.combined(with: .opacity))
            } else if isAnimating {
                spinningPreview
            } else {
                RecommendationCard(
                    card: lane.selectedItem,
                    isSaved: isSaved,
                    onLike: onLike,
                    onRefresh: onRefresh,
                    onDetails: onDetails,
                    onNotInterested: onNotInterested
                )
            }
        }
        .onChange(of: isAnimating) { _, animating in
            if animating {
                startAnimation()
            } else if !showFinal {
                showFinal = true
            }
        }
        .onAppear {
            if isAnimating {
                startAnimation()
            } else {
                showFinal = true
            }
        }
        .onDisappear {
            timer?.invalidate()
        }
    }

    private var spinningPreview: some View {
        let candidates = lane.animationCandidates
        let card = candidates[min(currentIndex, candidates.count - 1)]

        return VStack {
            CachedAsyncImage(url: card.imageUrl.flatMap(URL.init(string:)), category: card.type)
                .frame(height: 120)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            Text(card.title)
                .font(.caption)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .background(AppColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .accessibilityHidden(true)
    }

    private func startAnimation() {
        showFinal = false
        currentIndex = 0

        let interval: TimeInterval = motionPreference == .reduced ? 0.15 : 0.08
        let totalSteps = lane.animationCandidates.count
        var step = 0

        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { t in
            step += 1
            currentIndex = min(step, totalSteps - 1)

            if step >= totalSteps + 2 {
                t.invalidate()
                withAnimation(motionPreference == .reduced ? .easeInOut(duration: 0.3) : .spring(response: 0.4)) {
                    showFinal = true
                }
                onAnimationComplete()
            }
        }
    }

    func skipToFinal() {
        timer?.invalidate()
        withAnimation(.easeInOut(duration: 0.2)) {
            showFinal = true
        }
        onAnimationComplete()
    }
}

struct EmptyStateView: View {
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "map")
                .font(.system(size: 48))
                .foregroundStyle(AppColors.accent.opacity(0.6))
            Text(title)
                .font(AppTypography.title())
            Text(message)
                .font(AppTypography.body())
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 8)
            }
        }
        .padding()
    }
}
