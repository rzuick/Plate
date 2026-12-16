import Foundation
import SwiftData

/// A log of something eaten.
@Model
final class IntakeEntry {
    var date: Date
    var food: FoodItem?
    /// Snapshots, so history still reads well if the food is later deleted.
    var foodName: String
    var groupRaw: String

    init(foodName: String, groupRaw: String, date: Date = .now) {
        self.foodName = foodName
        self.groupRaw = groupRaw
        self.date = date
    }

    /// The food's current group if it still exists (so reclassifying a food
    /// updates the balance chart), otherwise the snapshot.
    var group: FoodGroup {
        food?.group ?? FoodGroup(rawValue: groupRaw) ?? .grains
    }

    var displayName: String {
        food?.name ?? foodName
    }

    /// Value snapshot for SuggestionEngine.
    var record: IntakeRecord {
        IntakeRecord(foodID: food?.foodID, group: group, date: date)
    }
}

extension IntakeEntry {
    /// Logs that `food` was eaten. Inserts first, then links the relationship,
    /// which is the safe order for SwiftData.
    @discardableResult
    static func log(_ food: FoodItem, at date: Date = .now, in context: ModelContext) -> IntakeEntry {
        let entry = IntakeEntry(foodName: food.name, groupRaw: food.groupRaw, date: date)
        context.insert(entry)
        entry.food = food
        return entry
    }
}
