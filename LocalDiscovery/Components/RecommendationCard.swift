import SwiftUI

struct RecommendationCard: View {
    let card: DisplayCard
    let isSaved: Bool
    var onLike: () -> Void
    var onRefresh: () -> Void
    var onDetails: () -> Void
    var onNotInterested: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                CachedAsyncImage(url: card.imageUrl.flatMap(URL.init(string:)), category: card.type)
                    .frame(height: 120)
                    .clipped()

                Text(card.typeBadge)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .padding(8)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(card.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text(card.timingSummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack {
                    Text(card.priceLabel)
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color(.tertiarySystemFill))
                        .clipShape(Capsule())

                    Spacer()
                }

                Text(card.explanation.headline)
                    .font(.caption)
                    .foregroundStyle(AppColors.accent)
                    .lineLimit(2)
            }
            .padding(10)

            HStack(spacing: 0) {
                cardAction(icon: isSaved ? "heart.fill" : "heart", label: "Save", action: onLike)
                cardAction(icon: "arrow.clockwise", label: "Refresh", action: onRefresh)
                cardAction(icon: "info.circle", label: "Details", action: onDetails)
                cardAction(icon: "hand.thumbsdown", label: "Pass", action: onNotInterested)
            }
            .background(Color(.tertiarySystemFill).opacity(0.5))
        }
        .background(AppColors.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(card.title), \(card.typeBadge), \(card.timingSummary), \(card.priceLabel)")
    }

    private func cardAction(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.caption)
                Text(label)
                    .font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
