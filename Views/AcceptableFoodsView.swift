import SwiftUI
import SwiftData

/// Manage your foods: reclassify, rest ("not today"), or remove.
struct AcceptableFoodsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \FoodItem.name) private var foods: [FoodItem]
    @AppStorage("lastReviewDate") private var lastReviewDate: Double = 0

    @State private var foodToRemove: FoodItem?

    var body: some View {
        NavigationStack {
            List {
                if foods.isEmpty {
                    ContentUnavailableView(
                        "No foods yet",
                        systemImage: "fork.knife",
                        description: Text("Foods you add from the Add tab will show up here.")
                    )
                }

                ForEach(FoodGroup.allCases) { group in
                    let items = foods.filter { $0.group == group }
                    if !items.isEmpty {
                        Section {
                            ForEach(items) { food in
                                NavigationLink {
                                    FoodEditView(food: food)
                                } label: {
                                    FoodRow(food: food)
                                }
                                .swipeActions(edge: .leading) {
                                    Button(food.isMuted ? "Bring back" : "Not today",
                                           systemImage: food.isMuted ? "arrow.uturn.backward" : "moon") {
                                        food.isMuted.toggle()
                                    }
                                    .tint(Theme.accent)
                                }
                                .swipeActions(edge: .trailing) {
                                    Button("Remove", systemImage: "trash") { foodToRemove = food }
                                        .tint(Theme.subdued)
                                }
                                .contextMenu {
                                    Button(food.isMuted ? "Bring back" : "Not today",
                                           systemImage: food.isMuted ? "arrow.uturn.backward" : "moon") {
                                        food.isMuted.toggle()
                                    }
                                    Menu("Move to group", systemImage: "square.grid.2x2") {
                                        ForEach(FoodGroup.allCases) { target in
                                            Button(target.displayName, systemImage: target.symbolName) {
                                                food.group = target
                                            }
                                            .disabled(target == food.group)
                                        }
                                    }
                                    Button("Remove", systemImage: "trash") { foodToRemove = food }
                                }
                            }
                        } header: {
                            Label(group.displayName, systemImage: group.symbolName)
                        }
                    }
                }

                Section {
                    ReminderSettingsView()
                } header: {
                    Text("Weekly check-in")
                } footer: {
                    Text("Swipe right on a food to rest it for a while. Rested foods stay on your list but aren't suggested.")
                }
            }
            .navigationTitle("My foods")
            .onAppear {
                // Opening this list counts as the weekly review.
                lastReviewDate = Date.now.timeIntervalSince1970
            }
            .confirmationDialog(
                "Remove \(foodToRemove?.name ?? "this food") from your list?",
                isPresented: Binding(get: { foodToRemove != nil }, set: { if !$0 { foodToRemove = nil } }),
                titleVisibility: .visible
            ) {
                Button("Remove from my list") {
                    if let food = foodToRemove { context.delete(food) }
                    foodToRemove = nil
                }
                Button("Keep it", role: .cancel) { foodToRemove = nil }
            } message: {
                Text("What you've already logged stays in your history. You can also rest a food instead.")
            }
        }
    }
}

private struct FoodRow: View {
    let food: FoodItem

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(food.name)
                if let brand = food.brand {
                    Text(brand).font(.caption).foregroundStyle(.secondary)
                }
                if let last = food.lastEaten {
                    Text("Last had \(last.formatted(.relative(presentation: .named)))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if food.isMuted {
                Label("Resting", systemImage: "moon")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .opacity(food.isMuted ? 0.6 : 1)
    }
}

/// Edit one food's name, group, and resting state.
private struct FoodEditView: View {
    @Bindable var food: FoodItem

    var body: some View {
        Form {
            Section("Name") {
                TextField("Food name", text: $food.name)
                if let brand = food.brand {
                    Text(brand).foregroundStyle(.secondary)
                }
            }
            Section {
                Picker("Food group", selection: $food.group) {
                    ForEach(FoodGroup.allCases) { group in
                        Label(group.displayName, systemImage: group.symbolName).tag(group)
                    }
                }
            }
            Section {
                Toggle("Resting (not today)", isOn: $food.isMuted)
            } footer: {
                Text("Resting foods stay on your list but aren't suggested until you bring them back.")
            }
            if let last = food.lastEaten {
                Section {
                    LabeledContent("Last had", value: last.formatted(date: .abbreviated, time: .shortened))
                    LabeledContent("Times logged", value: "\(food.intakes.count)")
                }
            }
        }
        .navigationTitle(food.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Toggle and schedule for the weekly local notification.
private struct ReminderSettingsView: View {
    @AppStorage("reminderEnabled") private var enabled = false
    @AppStorage("reminderWeekday") private var weekday = 1   // Sunday
    @AppStorage("reminderHour") private var hour = 10
    @State private var permissionDenied = false

    var body: some View {
        Group {
            Toggle("Gentle weekly reminder", isOn: $enabled)
            if enabled {
                Picker("Day", selection: $weekday) {
                    ForEach(1...7, id: \.self) { day in
                        Text(Calendar.current.weekdaySymbols[day - 1]).tag(day)
                    }
                }
                Picker("Time", selection: $hour) {
                    ForEach(6...21, id: \.self) { h in
                        Text(Self.label(forHour: h)).tag(h)
                    }
                }
            }
            if permissionDenied {
                Text("Notifications are off for Plate in Settings, so the reminder can't appear. The check-in on Home still works.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .onChange(of: enabled) { update() }
        .onChange(of: weekday) { update() }
        .onChange(of: hour) { update() }
    }

    @MainActor
    private func update() {
        guard enabled else {
            ReminderManager.cancel()
            return
        }
        Task {
            let ok = await ReminderManager.scheduleWeekly(weekday: weekday, hour: hour)
            permissionDenied = !ok
            if !ok { enabled = false }
        }
    }

    private static func label(forHour hour: Int) -> String {
        let date = Calendar.current.date(from: DateComponents(hour: hour)) ?? .now
        return date.formatted(date: .omitted, time: .shortened)
    }
}
