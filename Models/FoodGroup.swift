import Foundation

/// The food-pyramid groups Plate balances across.
///
/// This file is Foundation-only on purpose, so the suggestion logic that
/// depends on it stays pure and unit-testable. Colors live in Theme.swift.
enum FoodGroup: String, CaseIterable, Codable, Identifiable, Sendable {
    case grains
    case vegetables
    case fruits
    case dairy
    case protein
    case treats

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .grains: "Grains"
        case .vegetables: "Vegetables"
        case .fruits: "Fruits"
        case .dairy: "Dairy"
        case .protein: "Protein"
        case .treats: "Fats & Sweets"
        }
    }

    /// Short phrase used inside gentle suggestion copy ("Adding some fruit…").
    var phrase: String {
        switch self {
        case .grains: "something grain-based"
        case .vegetables: "a vegetable"
        case .fruits: "some fruit"
        case .dairy: "something dairy"
        case .protein: "some protein"
        case .treats: "a treat"
        }
    }

    /// SF Symbol for the group.
    var symbolName: String {
        switch self {
        case .grains: "basket"
        case .vegetables: "carrot"
        case .fruits: "leaf"
        case .dairy: "cup.and.saucer"
        case .protein: "fish"
        case .treats: "birthday.cake"
        }
    }

    /// A gentle share-of-the-week target, loosely based on the food pyramid.
    /// These are a direction, not a rule: the engine only uses them to decide
    /// which group to *add* from. Targets sum to 1.0.
    var varietyTarget: Double {
        switch self {
        case .grains: 0.25
        case .vegetables: 0.22
        case .fruits: 0.18
        case .protein: 0.15
        case .dairy: 0.13
        case .treats: 0.07
        }
    }
}
