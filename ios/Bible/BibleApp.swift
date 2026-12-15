import SwiftUI

@main
struct BibleApp: App {
    @State private var store = BibleStore()

    init() {
        Theme.applyNavigationBarStyle()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
        }
    }
}

struct ContentView: View {
    @Environment(BibleStore.self) private var store

    var body: some View {
        @Bindable var store = store
        if let error = store.loadError {
            ContentUnavailableView("Bible indisponible",
                                   systemImage: "exclamationmark.triangle",
                                   description: Text(error))
        } else {
            TabView(selection: $store.selectedTab) {
                HomeView()
                    .tabItem { Label("Accueil", systemImage: "house") }
                    .tag(AppTab.home)
                ReaderView()
                    .tabItem { Label("Lire", systemImage: "book") }
                    .tag(AppTab.read)
                SearchView()
                    .tabItem { Label("Rechercher", systemImage: "magnifyingglass") }
                    .tag(AppTab.search)
                ParallelsListView()
                    .tabItem { Label("Récits", systemImage: "arrow.left.arrow.right") }
                    .tag(AppTab.parallels)
                TraditionsView()
                    .tabItem { Label("Traditions", systemImage: "building.columns") }
                    .tag(AppTab.traditions)
            }
            .tint(Theme.accent)
        }
    }
}
