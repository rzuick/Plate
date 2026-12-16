import SwiftUI
import SwiftData

enum AppTab: Hashable {
    case home, add, foods
}

@main
struct PlateApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [FoodItem.self, IntakeEntry.self])
    }
}

struct RootView: View {
    @State private var tab: AppTab = .home

    var body: some View {
        TabView(selection: $tab) {
            HomeView(selectedTab: $tab)
                .tabItem { Label("Home", systemImage: "house") }
                .tag(AppTab.home)

            SearchAddView()
                .tabItem { Label("Add", systemImage: "plus.magnifyingglass") }
                .tag(AppTab.add)

            AcceptableFoodsView()
                .tabItem { Label("My Foods", systemImage: "list.bullet") }
                .tag(AppTab.foods)
        }
        .tint(Theme.accent)
    }
}
