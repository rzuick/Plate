import XCTest
@testable import Plate

final class FoodGroupClassifierTests: XCTestCase {

    func testUSDACategories() {
        let cases: [(String, FoodGroup)] = [
            ("Dairy and Egg Products", .dairy),
            ("Cereal Grains and Pasta", .grains),
            ("Breakfast Cereals", .grains),
            ("Fruits and Fruit Juices", .fruits),
            ("Vegetables and Vegetable Products", .vegetables),
            ("Poultry Products", .protein),
            ("Legumes and Legume Products", .protein),
            ("Sweets", .treats),
            ("Chips, Pretzels & Snacks", .treats),
            ("Bread & Buns", .grains),
            ("Cheese", .dairy),
        ]
        for (category, expected) in cases {
            XCTAssertEqual(FoodGroupClassifier.classify(category: category, description: ""),
                           expected, category)
        }
    }

    func testFallsBackToDescription() {
        XCTAssertEqual(FoodGroupClassifier.classify(category: nil, description: "Chicken nuggets"), .protein)
        XCTAssertEqual(FoodGroupClassifier.classify(category: "Beverages", description: "Apple juice"), .fruits)
        XCTAssertEqual(FoodGroupClassifier.classify(category: nil, description: "Plain white rice"), .grains)
    }

    func testWholeWordMatching() {
        // "pea" must not match "peanut", and "pie" must not match "piece".
        XCTAssertEqual(FoodGroupClassifier.classify(category: nil, description: "Peanut butter"), .protein)
        XCTAssertNotEqual(FoodGroupClassifier.classify(category: nil, description: "Cheese piece"), .treats)
    }

    func testUnknownReturnsNil() {
        XCTAssertNil(FoodGroupClassifier.classify(category: "Spices and Herbs", description: "Paprika"))
    }
}
