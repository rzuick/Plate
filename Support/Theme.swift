import SwiftUI

/// Calm, low-saturation palette. No red anywhere near food.
enum Theme {
    static let accent = adaptive(light: (0.38, 0.56, 0.52), dark: (0.55, 0.74, 0.69))   // soft sage
    static let background = Color(uiColor: .systemGroupedBackground)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
    static let track = Color(uiColor: .tertiarySystemFill)
    static let subdued = adaptive(light: (0.55, 0.57, 0.60), dark: (0.45, 0.47, 0.50)) // used instead of red for "remove"

    static func adaptive(light: (Double, Double, Double), dark: (Double, Double, Double)) -> Color {
        Color(uiColor: UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        })
    }
}

extension FoodGroup {
    var color: Color {
        switch self {
        case .grains:     Theme.adaptive(light: (0.82, 0.71, 0.52), dark: (0.74, 0.64, 0.47)) // wheat
        case .vegetables: Theme.adaptive(light: (0.53, 0.70, 0.55), dark: (0.48, 0.64, 0.50)) // sage green
        case .fruits:     Theme.adaptive(light: (0.89, 0.66, 0.55), dark: (0.80, 0.60, 0.50)) // apricot
        case .dairy:      Theme.adaptive(light: (0.60, 0.72, 0.84), dark: (0.53, 0.65, 0.77)) // powder blue
        case .protein:    Theme.adaptive(light: (0.70, 0.62, 0.78), dark: (0.63, 0.56, 0.71)) // lavender
        case .treats:     Theme.adaptive(light: (0.86, 0.68, 0.76), dark: (0.77, 0.60, 0.68)) // dusty pink
        }
    }
}

/// The reusable rounded card used across the app.
struct Card<Content: View>: View {
    private let title: String?
    private let systemImage: String?
    private let content: Content

    init(_ title: String? = nil, systemImage: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title {
                Group {
                    if let systemImage {
                        Label(title, systemImage: systemImage)
                    } else {
                        Text(title)
                    }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

/// Small tinted capsule showing a food group.
struct GroupBadge: View {
    let group: FoodGroup

    var body: some View {
        Label(group.displayName, systemImage: group.symbolName)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(group.color.opacity(0.25), in: Capsule())
            .foregroundStyle(.primary)
    }
}
