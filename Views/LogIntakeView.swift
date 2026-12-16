import SwiftUI
import SwiftData

/// Quick "I ate this" sheet. Recently eaten foods come first for one-tap logging.
struct LogIntakeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \FoodItem.name) private var foods: [FoodItem]

    @State private var filter = ""
    @State private var when = Date.now

    private var visibleFoods: [FoodItem] {
        let term = filter.trimmingCharacters(in: .whitespacesAndNewlines)
        let matching = term.isEmpty ? foods : foods.filter { $0.name.localizedCaseInsensitiveContains(term) }
        return matching.sorted { a, b in
            switch (a.lastEaten, b.lastEaten) {
            case let (da?, db?): return da > db
            case (.some, .none): return true
            case (.none, .some): return false
            case (.none, .none): return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    DatePicker("When", selection: $when, in: ...Date.now)
                }
                Section("Your foods") {
                    if visibleFoods.isEmpty {
                        Text("No foods match. You can add new ones from the Add tab.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(visibleFoods) { food in
                        Button {
                            IntakeEntry.log(food, at: when, in: context)
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: food.group.symbolName)
                                    .foregroundStyle(food.group.color)
                                    .frame(width: 24)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(food.name).foregroundStyle(.primary)
                                    if let brand = food.brand {
                                        Text(brand).font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if food.isMuted {
                                    Text("Resting").font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .searchable(text: $filter, prompt: "Find a food")
            .navigationTitle("I ate…")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
