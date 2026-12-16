import Foundation

// Pure logic: no SwiftUI, no SwiftData. Models convert themselves to these
// value types (FoodItem.choice, IntakeEntry.record) so this file is easy to test.

/// A food the engine may suggest.
struct FoodChoice: Hashable, Sendable {
    let id: UUID
    let name: String
    let group: FoodGroup
    let isMuted: Bool
}

/// Something that was eaten.
struct IntakeRecord: Hashable, Sendable {
    /// nil if the food has since been deleted.
    let foodID: UUID?
    let group: FoodGroup
    let date: Date
}

/// One group's slice of the week.
struct GroupBalance: Identifiable, Hashable, Sendable {
    let group: FoodGroup
    let count: Int
    /// Share of everything logged this week (0...1). 0 when nothing is logged.
    let share: Double

    var id: FoodGroup { group }
    var target: Double { group.varietyTarget }
    /// Positive means "room to add more from this group".
    var gap: Double { target - share }
}

struct Suggestion: Hashable, Sendable {
    let food: FoodChoice
    let reason: String
}

enum SuggestionEngine {
    static let windowDays = 7

    /// Intake within the last `windowDays` days.
    static func recent(_ intakes: [IntakeRecord],
                       now: Date = .now,
                       calendar: Calendar = .current) -> [IntakeRecord] {
        guard let start = calendar.date(byAdding: .day, value: -windowDays, to: now) else {
            return intakes
        }
        return intakes.filter { $0.date > start && $0.date <= now }
    }

    /// Per-group counts and shares for the last week, in FoodGroup order.
    static func balance(intakes: [IntakeRecord],
                        now: Date = .now,
                        calendar: Calendar = .current) -> [GroupBalance] {
        let week = recent(intakes, now: now, calendar: calendar)
        let total = week.count
        return FoodGroup.allCases.map { group in
            let count = week.filter { $0.group == group }.count
            let share = total == 0 ? 0 : Double(count) / Double(total)
            return GroupBalance(group: group, count: count, share: share)
        }
    }

    /// Suggests one of the user's own acceptable foods, from whichever group is
    /// furthest below its gentle target this week.
    ///
    /// - Never suggests a muted food, the last thing eaten, or anything in `skipping`
    ///   (foods the user passed over with "another idea").
    /// - Within a group, prefers the food eaten least recently, so the whole list rotates.
    /// - Only ever adds: no group is ever treated as "too much".
    static func suggest(foods: [FoodChoice],
                        intakes: [IntakeRecord],
                        skipping: Set<UUID> = [],
                        now: Date = .now,
                        calendar: Calendar = .current) -> Suggestion? {
        let lastEatenID = intakes.max(by: { $0.date < $1.date })?.foodID

        let available = foods.filter {
            !$0.isMuted && $0.id != lastEatenID && !skipping.contains($0.id)
        }
        guard !available.isEmpty else { return nil }

        let lastDates: [UUID: Date] = Dictionary(
            intakes.compactMap { record in record.foodID.map { ($0, record.date) } },
            uniquingKeysWith: { max($0, $1) }
        )

        func leastRecentlyEaten(_ candidates: [FoodChoice]) -> FoodChoice? {
            candidates.min { a, b in
                let dateA = lastDates[a.id] ?? .distantPast
                let dateB = lastDates[b.id] ?? .distantPast
                if dateA != dateB { return dateA < dateB }
                return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }
        }

        let order = FoodGroup.allCases
        let groupsWithRoom = balance(intakes: intakes, now: now, calendar: calendar)
            .filter { $0.gap > 0 }
            .sorted { lhs, rhs in
                if lhs.gap != rhs.gap { return lhs.gap > rhs.gap }
                return order.firstIndex(of: lhs.group)! < order.firstIndex(of: rhs.group)!
            }

        for balance in groupsWithRoom {
            if let pick = leastRecentlyEaten(available.filter { $0.group == balance.group }) {
                return Suggestion(
                    food: pick,
                    reason: "Adding \(balance.group.phrase) could bring a little variety to your week."
                )
            }
        }

        // Every group with room has no available foods: offer anything for variety.
        if let pick = leastRecentlyEaten(available) {
            return Suggestion(food: pick, reason: "Something from your list, for a little variety.")
        }
        return nil
    }
}
