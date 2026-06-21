import SwiftUI

enum AppColors {
    static let background = Color(.systemGroupedBackground)
    static let cardBackground = Color(.secondarySystemGroupedBackground)
    static let accent = Color(red: 0.18, green: 0.44, blue: 0.85)
    static let accentSecondary = Color(red: 0.95, green: 0.55, blue: 0.2)
    static let success = Color.green
    static let textPrimary = Color.primary
    static let textSecondary = Color.secondary
}

enum AppTypography {
    static func title() -> Font { .title2.weight(.bold) }
    static func headline() -> Font { .headline }
    static func body() -> Font { .body }
    static func caption() -> Font { .caption }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(AppColors.accent.opacity(configuration.isPressed ? 0.8 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(AppColors.accent)
            .frame(maxWidth: .infinity)
            .padding()
            .background(AppColors.accent.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct TagChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(isSelected ? AppColors.accent : Color(.tertiarySystemFill))
                .foregroundStyle(isSelected ? .white : .primary)
                .clipShape(Capsule())
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
