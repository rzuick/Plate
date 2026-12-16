import Foundation

/// Maps a USDA food category (and, failing that, the food's description) to a
/// FoodGroup. Intentionally simple keyword rules: it's a best guess the user
/// can always change, and the first place to tune.
enum FoodGroupClassifier {

    static func classify(category: String?, description: String) -> FoodGroup? {
        if let category, let group = match(category, rules: categoryRules) {
            return group
        }
        return match(description, rules: descriptionRules)
    }

    // MARK: - Rules (checked in order; first match wins)

    /// USDA categories, e.g. "Dairy and Egg Products", "Cereal Grains and Pasta",
    /// or branded ones like "Chips, Pretzels & Snacks".
    private static let categoryRules: [(FoodGroup, [String])] = [
        (.treats, ["sweet", "candy", "candies", "dessert", "cookie", "cake", "pastry", "pastries",
                   "pie", "donut", "doughnut", "ice cream", "frozen yogurt", "chocolate", "chip",
                   "pretzel", "popcorn", "snack", "fats and oils", "oil", "soda", "soft drink"]),
        (.fruits, ["fruit", "berry", "berries"]),
        (.vegetables, ["vegetable", "potato", "potatoes", "salad", "pickle", "olive", "pepper"]),
        (.dairy, ["dairy", "milk", "cheese", "yogurt", "cream"]),
        (.protein, ["poultry", "beef", "pork", "lamb", "veal", "game", "finfish", "shellfish",
                    "seafood", "fish", "meat", "sausage", "egg", "legume", "bean", "nut", "seed",
                    "tofu", "luncheon"]),
        (.grains, ["grain", "cereal", "pasta", "bread", "bun", "baked", "cracker", "rice",
                   "tortilla", "bagel", "muffin", "pancake", "waffle", "flour", "oat"]),
    ]

    /// Common foods by name, for results with no useful category.
    private static let descriptionRules: [(FoodGroup, [String])] = [
        (.treats, ["candy", "candies", "cookie", "cake", "cupcake", "brownie", "pie", "donut",
                   "doughnut", "ice cream", "chocolate", "chip", "fries", "popcorn", "soda",
                   "gummy", "gummies", "marshmallow", "frosting"]),
        (.fruits, ["fruit", "apple", "applesauce", "banana", "grape", "berry", "berries",
                   "strawberry", "strawberries", "blueberry", "blueberries", "orange", "mango",
                   "peach", "pear", "melon", "watermelon", "pineapple", "raisin", "clementine",
                   "kiwi", "cherry", "cherries"]),
        (.dairy, ["milk", "cheese", "yogurt", "yoghurt", "cheddar", "mozzarella", "string cheese"]),
        (.protein, ["chicken", "turkey", "beef", "pork", "ham", "bacon", "sausage", "hot dog",
                    "egg", "fish", "salmon", "tuna", "shrimp", "nugget", "peanut", "peanut butter",
                    "almond", "bean", "tofu", "meatball", "hamburger", "burger"]),
        (.grains, ["bread", "toast", "pasta", "noodle", "spaghetti", "macaroni", "rice", "cereal",
                   "oatmeal", "oat", "cracker", "bagel", "tortilla", "waffle", "pancake",
                   "muffin", "pretzel", "roll", "bun", "biscuit", "pizza", "cornflakes"]),
        (.vegetables, ["vegetable", "carrot", "broccoli", "peas", "corn", "potato", "potatoes",
                       "cucumber", "lettuce", "spinach", "green bean", "celery", "tomato",
                       "tomatoes", "pepper", "squash", "zucchini", "edamame"]),
    ]

    // MARK: - Matching

    /// Single-word keywords match a whole word or its simple plural ("cookie" ↔
    /// "cookies") so "pea" never matches "peanut". Multi-word keywords match as
    /// a phrase.
    private static func match(_ text: String, rules: [(FoodGroup, [String])]) -> FoodGroup? {
        let lowered = text.lowercased()
        let words = Set(
            lowered
                .split(whereSeparator: { !$0.isLetter })
                .map(String.init)
        )
        for (group, keywords) in rules {
            for keyword in keywords {
                if keyword.contains(" ") {
                    if lowered.contains(keyword) { return group }
                } else if words.contains(keyword)
                            || words.contains(keyword + "s")
                            || words.contains(keyword + "es") {
                    return group
                }
            }
        }
        return nil
    }
}
