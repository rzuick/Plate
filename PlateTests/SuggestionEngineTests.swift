import XCTest
@testable import Plate

final class SuggestionEngineTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let calendar = Calendar(identifier: .gregorian)

    private func food(_ name: String, _ group: FoodGroup, muted: Bool = false) -> FoodChoice {
        FoodChoice(id: UUID(), name: name, group: group, isMuted: muted)
    }

    private func ate(_ food: FoodChoice, daysAgo: Double) -> IntakeRecord {
        IntakeRecord(foodID: food.id, group: food.group, date: now.addingTimeInterval(-daysAgo * 86_400))
    }

    func testBalanceIgnoresIntakeOlderThanAWeek() {
        let toast = food("Toast", .grains)
        let balance = SuggestionEngine.balance(
            intakes: [ate(toast, daysAgo: 1), ate(toast, daysAgo: 10)],
            now: now, calendar: calendar
        )
        let grains = balance.first { $0.group == .grains }!
        XCTAssertEqual(grains.count, 1)
        XCTAssertEqual(grains.share, 1.0, accuracy: 0.0001)
    }

    func testBalanceIsZeroWhenNothingLogged() {
        let balance = SuggestionEngine.balance(intakes: [], now: now, calendar: calendar)
        XCTAssertEqual(balance.count, FoodGroup.allCases.count)
        XCTAssertTrue(balance.allSatisfy { $0.count == 0 && $0.share == 0 })
    }

    func testSuggestsFromGroupFurthestBelowTarget() {
        let toast = food("Toast", .grains)
        let apple = food("Apple slices", .fruits)
        let intakes = [ate(toast, daysAgo: 1), ate(toast, daysAgo: 2)]
        let suggestion = SuggestionEngine.suggest(foods: [toast, apple], intakes: intakes,
                                                  now: now, calendar: calendar)
        XCTAssertEqual(suggestion?.food, apple)
    }

    func testNeverSuggestsLastEatenOrMutedFoods() {
        let toast = food("Toast", .grains)
        let rice = food("Rice", .grains, muted: true)
        let intakes = [ate(toast, daysAgo: 0.1)]
        XCTAssertNil(SuggestionEngine.suggest(foods: [toast, rice], intakes: intakes,
                                              now: now, calendar: calendar))
    }

    func testSkippingMovesToAnotherFood() {
        let apple = food("Apple slices", .fruits)
        let banana = food("Banana", .fruits)
        let first = SuggestionEngine.suggest(foods: [apple, banana], intakes: [], now: now, calendar: calendar)
        XCTAssertNotNil(first)
        let second = SuggestionEngine.suggest(foods: [apple, banana], intakes: [],
                                              skipping: [first!.food.id], now: now, calendar: calendar)
        XCTAssertNotNil(second)
        XCTAssertNotEqual(first?.food, second?.food)
    }

    func testPrefersLeastRecentlyEatenWithinGroup() {
        let apple = food("Apple slices", .fruits)
        let banana = food("Banana", .fruits)
        let toast = food("Toast", .grains)
        let intakes = [ate(apple, daysAgo: 3), ate(banana, daysAgo: 5), ate(toast, daysAgo: 0.1)]
        let suggestion = SuggestionEngine.suggest(foods: [apple, banana, toast], intakes: intakes,
                                                  now: now, calendar: calendar)
        XCTAssertEqual(suggestion?.food, banana)
    }

    func testFallsBackToAnyFoodWhenNoGroupHasRoom() {
        // Only grains on the list and only grains eaten: grains are above target,
        // but the engine should still offer something rather than nothing.
        let toast = food("Toast", .grains)
        let pasta = food("Pasta", .grains)
        let intakes = [ate(toast, daysAgo: 0.1)]
        let suggestion = SuggestionEngine.suggest(foods: [toast, pasta], intakes: intakes,
                                                  now: now, calendar: calendar)
        XCTAssertEqual(suggestion?.food, pasta)
    }

    func testTargetsSumToOne() {
        let sum = FoodGroup.allCases.reduce(0) { $0 + $1.varietyTarget }
        XCTAssertEqual(sum, 1.0, accuracy: 0.0001)
    }
}
