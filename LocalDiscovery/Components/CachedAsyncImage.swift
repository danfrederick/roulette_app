import SwiftUI

struct CachedAsyncImage: View {
    let url: URL?
    let category: String

    var body: some View {
        Group {
            if let url {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        placeholder
                    case .empty:
                        ProgressView()
                    @unknown default:
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }
        .accessibilityLabel("\(category) image")
    }

    private var placeholder: some View {
        ZStack {
            LinearGradient(
                colors: [AppColors.accent.opacity(0.3), AppColors.accentSecondary.opacity(0.3)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: iconForCategory(category))
                .font(.largeTitle)
                .foregroundStyle(.white.opacity(0.8))
        }
    }

    private func iconForCategory(_ category: String) -> String {
        switch category.lowercased() {
        case "event": return "calendar"
        case "place": return "mappin.and.ellipse"
        case "class": return "book"
        case "volunteer": return "heart"
        case "outdoor": return "leaf"
        default: return "star"
        }
    }
}
