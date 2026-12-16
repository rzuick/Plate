import SwiftUI

/// The "gentle idea" card. Always an invitation, always dismissible.
struct SuggestionView: View {
    let suggestion: Suggestion?
    let hasSkipped: Bool
    var onAte: () -> Void
    var onAnother: () -> Void
    var onStartOver: () -> Void
    var onHide: () -> Void

    var body: some View {
        Card {
            HStack {
                Label("A gentle idea", systemImage: "sparkles")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button(action: onHide) {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(6)
                }
                .accessibilityLabel("Hide suggestion")
            }

            if let suggestion {
                Text(suggestion.food.name)
                    .font(.title2.weight(.semibold))
                GroupBadge(group: suggestion.food.group)
                Text(suggestion.reason)
                    .foregroundStyle(.secondary)
                HStack {
                    Button("I had this", action: onAte)
                        .buttonStyle(.borderedProminent)
                    Button("Another idea", action: onAnother)
                        .buttonStyle(.bordered)
                }
                Text("Only if you feel like it. There's no wrong choice.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Text("No more ideas right now, and that's okay.")
                    .foregroundStyle(.secondary)
                if hasSkipped {
                    Button("Start the ideas over", action: onStartOver)
                        .buttonStyle(.bordered)
                }
            }
        }
    }
}
