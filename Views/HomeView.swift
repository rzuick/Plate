import SwiftUI
import SwiftData

struct HomeView: View {
    @Binding var selectedTab: AppTab

    @Environment(\.modelContext) private var context
    @Query(sort: \FoodItem.name) private var foods: [FoodItem]
    @Query(sort: \IntakeEntry.date, order: .reverse) private var intakes: [IntakeEntry]

    @AppStorage("lastReviewDate") private var lastReviewDate: Double = 0
    @AppStorage("nudgeSnoozedUntil") private var nudgeSnoozedUntil: Double = 0

    @State private var showingLog = false
    @State private var skipped: Set<UUID> = []
    @State private var suggestionHidden = false

    private static let week: TimeInterval = 7 * 24 * 60 * 60

    private var records: [IntakeRecord] { intakes.map(\.record) }

    private var suggestion: Suggestion? {
        SuggestionEngine.suggest(foods: foods.map(\.choice), intakes: records, skipping: skipped)
    }

    private var balance: [GroupBalance] {
        SuggestionEngine.balance(intakes: records)
    }

    private var showWeeklyNudge: Bool {
        let now = Date.now.timeIntervalSince1970
        return !foods.isEmpty
            && lastReviewDate > 0
            && now - lastReviewDate > Self.week
            && now > nudgeSnoozedUntil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if foods.isEmpty {
                        welcomeCard
                    } else {
                        if showWeeklyNudge { weeklyNudge }
                        if !suggestionHidden {
                            SuggestionView(
                                suggestion: suggestion,
                                hasSkipped: !skipped.isEmpty,
                                onAte: logSuggested,
                                onAnother: { if let s = suggestion { skipped.insert(s.food.id) } },
                                onStartOver: { skipped = [] },
                                onHide: { withAnimation { suggestionHidden = true } }
                            )
                        }
                        lastEatenCard
                        balanceCard
                    }
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle("Plate")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("I ate…", systemImage: "plus.circle") { showingLog = true }
                        .disabled(foods.isEmpty)
                }
            }
            .sheet(isPresented: $showingLog) {
                LogIntakeView()
            }
            .onAppear {
                // Start the weekly clock the first time the app opens.
                if lastReviewDate == 0 { lastReviewDate = Date.now.timeIntervalSince1970 }
            }
        }
    }

    // MARK: - Cards

    private var welcomeCard: some View {
        Card("Welcome", systemImage: "hand.wave") {
            Text("Start by adding a few foods you're comfortable eating. Plate only ever suggests foods from your own list.")
                .foregroundStyle(.secondary)
            Button("Add foods") { selectedTab = .add }
                .buttonStyle(.borderedProminent)
        }
    }

    private var weeklyNudge: some View {
        Card("Weekly check-in", systemImage: "calendar") {
            Text("Want to look over your foods? You can add new ones, rest some for a while, or just leave things as they are.")
                .foregroundStyle(.secondary)
            HStack {
                Button("Look over my foods") { selectedTab = .foods }
                    .buttonStyle(.bordered)
                Spacer()
                Button("Not now") {
                    withAnimation {
                        nudgeSnoozedUntil = Date.now.timeIntervalSince1970 + 2 * 24 * 60 * 60
                    }
                }
                .foregroundStyle(.secondary)
            }
        }
    }

    private var lastEatenCard: some View {
        Card("Last eaten", systemImage: "clock") {
            if let last = intakes.first {
                HStack(alignment: .firstTextBaseline) {
                    Text(last.displayName).font(.title3.weight(.semibold))
                    Spacer()
                    Text(last.date.formatted(.relative(presentation: .named)))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                let earlier = intakes.dropFirst().prefix(3)
                if !earlier.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(Array(earlier)) { entry in
                            HStack {
                                Image(systemName: entry.group.symbolName)
                                    .foregroundStyle(entry.group.color)
                                    .frame(width: 22)
                                Text(entry.displayName)
                                Spacer()
                                Text(entry.date.formatted(.relative(presentation: .named)))
                                    .foregroundStyle(.secondary)
                            }
                            .font(.subheadline)
                        }
                    }
                }
            } else {
                Text("Nothing logged yet. Tap “I ate…” whenever you like.")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var balanceCard: some View {
        Card("This week's variety", systemImage: "chart.pie") {
            FoodGroupBreakdownChart(balance: balance)
            Text("Based on what you've logged in the last 7 days.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Actions

    private func logSuggested() {
        guard let suggestion,
              let food = foods.first(where: { $0.foodID == suggestion.food.id }) else { return }
        IntakeEntry.log(food, in: context)
        skipped = []
    }
}
