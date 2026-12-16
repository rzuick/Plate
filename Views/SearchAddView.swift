import SwiftUI
import SwiftData

/// A food about to be added, edited in AddFoodSheet.
struct PendingFood: Identifiable {
    let id = UUID()
    var name: String
    var brand: String?
    var fdcId: Int?
    var group: FoodGroup
    var groupWasGuessed: Bool
}

/// Search the USDA database (live, debounced) and add foods to your list.
struct SearchAddView: View {
    @Environment(\.modelContext) private var context
    @Query private var foods: [FoodItem]

    @State private var query = ""
    @State private var model = FoodSearchModel()
    @State private var pending: PendingFood?
    @State private var lastAdded: String?

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var savedNames: Set<String> { Set(foods.map { $0.name.lowercased() }) }
    private var savedIDs: Set<Int> { Set(foods.compactMap(\.fdcId)) }

    var body: some View {
        NavigationStack {
            List {
                if let lastAdded {
                    Section {
                        Label("Added \(lastAdded) to your foods", systemImage: "checkmark.circle")
                            .foregroundStyle(Theme.accent)
                    }
                }

                if trimmedQuery.isEmpty {
                    Section {
                        Text("Search for a food you're comfortable eating, like a favorite cereal, a brand of nuggets, or plain rice.")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Section {
                        Button {
                            let guess = FoodGroupClassifier.classify(category: nil, description: trimmedQuery)
                            pending = PendingFood(name: trimmedQuery, brand: nil, fdcId: nil,
                                                  group: guess ?? .grains, groupWasGuessed: true)
                        } label: {
                            Label("Add “\(trimmedQuery)” as my own food", systemImage: "plus.circle")
                        }
                        .disabled(savedNames.contains(trimmedQuery.lowercased()))
                    }

                    Section("From the USDA food database") {
                        if model.isSearching && model.results.isEmpty {
                            HStack { Spacer(); ProgressView(); Spacer() }
                        }
                        ForEach(model.results) { result in
                            resultRow(result)
                        }
                        if let message = model.message {
                            Text(message)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Add foods")
            .searchable(text: $query, prompt: "Search foods")
            .autocorrectionDisabled()
            .task(id: query) {
                // Debounce: this task is cancelled and restarted on every keystroke.
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                await model.search(query)
            }
            .sheet(item: $pending) { food in
                AddFoodSheet(food: food) { add($0) }
            }
        }
    }

    private func resultRow(_ result: FoodSearchResult) -> some View {
        let alreadySaved = savedIDs.contains(result.fdcId)
            || savedNames.contains(result.displayName.lowercased())
        return Button {
            let guess = result.suggestedGroup
            pending = PendingFood(name: result.displayName, brand: result.brand, fdcId: result.fdcId,
                                  group: guess ?? .grains, groupWasGuessed: guess == nil)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(result.displayName)
                        .foregroundStyle(.primary)
                    if let brand = result.brand {
                        Text(brand)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if alreadySaved {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Theme.accent)
                        .accessibilityLabel("Already in your foods")
                } else if let group = result.suggestedGroup {
                    Image(systemName: group.symbolName)
                        .foregroundStyle(group.color)
                        .accessibilityLabel(group.displayName)
                }
            }
        }
        .disabled(alreadySaved)
    }

    private func add(_ food: PendingFood) {
        let name = food.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        context.insert(FoodItem(name: name, group: food.group, brand: food.brand, fdcId: food.fdcId))
        withAnimation { lastAdded = name }
    }
}

/// Confirm name and group before adding.
struct AddFoodSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: PendingFood
    let onAdd: (PendingFood) -> Void

    init(food: PendingFood, onAdd: @escaping (PendingFood) -> Void) {
        _draft = State(initialValue: food)
        self.onAdd = onAdd
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Food name", text: $draft.name)
                    if let brand = draft.brand {
                        Text(brand).foregroundStyle(.secondary)
                    }
                }
                Section {
                    Picker("Food group", selection: $draft.group) {
                        ForEach(FoodGroup.allCases) { group in
                            Label(group.displayName, systemImage: group.symbolName).tag(group)
                        }
                    }
                } footer: {
                    Text(draft.groupWasGuessed
                         ? "This is a guess. Change it if it doesn't feel right."
                         : "Picked from the food database. You can change it anytime.")
                }
            }
            .navigationTitle("Add to my foods")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        onAdd(draft)
                        dismiss()
                    }
                    .disabled(draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
