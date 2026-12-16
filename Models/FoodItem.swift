import Foundation
import SwiftData

/// One food the user is comfortable eating: a "safe" or acceptable food.
@Model
final class FoodItem {
    /// Stable id used by the pure SuggestionEngine.
    var foodID: UUID
    var name: String
    var groupRaw: String
    var brand: String?
    /// USDA FoodData Central id, when the food came from search.
    var fdcId: Int?
    /// "Not today": muted foods are never suggested, but stay on the list.
    var isMuted: Bool
    var dateAdded: Date

    /// Deleting a food keeps its history (entries keep a name snapshot).
    @Relationship(deleteRule: .nullify, inverse: \IntakeEntry.food)
    var intakes: [IntakeEntry] = []

    init(name: String, group: FoodGroup, brand: String? = nil, fdcId: Int? = nil) {
        self.foodID = UUID()
        self.name = name
        self.groupRaw = group.rawValue
        self.brand = brand
        self.fdcId = fdcId
        self.isMuted = false
        self.dateAdded = .now
    }

    var group: FoodGroup {
        get { FoodGroup(rawValue: groupRaw) ?? .grains }
        set { groupRaw = newValue.rawValue }
    }

    var lastEaten: Date? {
        intakes.map(\.date).max()
    }

    /// Value snapshot for SuggestionEngine.
    var choice: FoodChoice {
        FoodChoice(id: foodID, name: name, group: group, isMuted: isMuted)
    }
}
