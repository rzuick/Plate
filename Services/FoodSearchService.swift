import Foundation
import Observation

/// One result from USDA FoodData Central search.
struct FoodSearchResult: Identifiable, Hashable, Decodable, Sendable {
    let fdcId: Int
    let description: String
    let dataType: String?
    let brandOwner: String?
    let brandName: String?
    let foodCategory: String?

    var id: Int { fdcId }

    /// USDA names are often ALL CAPS ("CHEDDAR CHEESE"); soften them.
    var displayName: String {
        description == description.uppercased() ? description.capitalized : description
    }

    var brand: String? {
        let raw = brandName ?? brandOwner
        guard let raw, !raw.isEmpty else { return nil }
        return raw == raw.uppercased() ? raw.capitalized : raw
    }

    var suggestedGroup: FoodGroup? {
        FoodGroupClassifier.classify(category: foodCategory, description: description)
    }
}

enum FoodSearchError: LocalizedError {
    case rateLimited
    case badResponse(Int)

    var errorDescription: String? {
        switch self {
        case .rateLimited:
            "The food database is busy right now. You can still add foods by name, or try again in a little while."
        case .badResponse:
            "Search isn't available right now. You can still add foods by name."
        }
    }
}

/// USDA FoodData Central search.
/// Get a free key at https://fdc.nal.usda.gov/api-key-signup.html and paste it
/// below. DEMO_KEY works for a few test searches but is rate-limited.
struct FoodSearchService: Sendable {
    static let apiKey = "DEMO_KEY"

    var session: URLSession = .shared

    func search(_ query: String, pageSize: Int = 25) async throws -> [FoodSearchResult] {
        var components = URLComponents(string: "https://api.nal.usda.gov/fdc/v1/foods/search")!
        components.queryItems = [
            URLQueryItem(name: "api_key", value: Self.apiKey),
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "pageSize", value: String(pageSize)),
            URLQueryItem(name: "dataType", value: "Foundation,SR Legacy,Survey (FNDDS),Branded"),
        ]

        let (data, response) = try await session.data(from: components.url!)
        guard let http = response as? HTTPURLResponse else { throw FoodSearchError.badResponse(0) }
        if http.statusCode == 429 { throw FoodSearchError.rateLimited }
        guard (200..<300).contains(http.statusCode) else { throw FoodSearchError.badResponse(http.statusCode) }

        let decoded = try JSONDecoder().decode(SearchResponse.self, from: data)

        // USDA returns many near-duplicates; keep the first of each name + brand.
        var seen = Set<String>()
        return decoded.foods.filter { food in
            seen.insert((food.description + "|" + (food.brand ?? "")).lowercased()).inserted
        }
    }

    private struct SearchResponse: Decodable {
        let foods: [FoodSearchResult]
    }
}

/// Live-search state for SearchAddView. Debouncing happens in the view with
/// `.task(id: query)`, which cancels the previous search on every keystroke.
@MainActor
@Observable
final class FoodSearchModel {
    private(set) var results: [FoodSearchResult] = []
    private(set) var isSearching = false
    private(set) var message: String?

    private let service: FoodSearchService

    init(service: FoodSearchService = FoodSearchService()) {
        self.service = service
    }

    func search(_ rawQuery: String) async {
        let term = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard term.count >= 2 else {
            results = []
            message = nil
            isSearching = false
            return
        }

        isSearching = true
        message = nil
        do {
            let found = try await service.search(term)
            guard !Task.isCancelled else { return }
            results = found
            if found.isEmpty {
                message = "No matches in the database. You can add it as your own food above."
            }
        } catch {
            guard !Task.isCancelled else { return }
            if (error as? URLError)?.code == .cancelled { return }
            results = []
            message = (error as? LocalizedError)?.errorDescription
                ?? "Search isn't available right now. You can still add foods by name."
        }
        isSearching = false
    }
}
