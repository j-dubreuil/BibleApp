import SwiftUI

struct SearchView: View {
    @Environment(BibleStore.self) private var store
    @State private var query = ""
    @State private var hits: [SearchHit] = []
    @State private var total = 0
    @State private var terms: [String] = []

    var body: some View {
        NavigationStack {
            List {
                if !hits.isEmpty {
                    Section {
                        ForEach(hits) { hit in
                            Button {
                                store.go(to: hit.bookCode, chapter: hit.chapter, verse: hit.verse)
                                store.selectedTab = .read
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(hit.reference)
                                        .font(.subheadline.bold())
                                        .foregroundStyle(.tint)
                                    Text(SearchQuery.highlighted(hit.text, terms: terms))
                                        .font(.system(.body, design: .serif))
                                        .foregroundStyle(.primary)
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    } header: {
                        Text(resultsHeader)
                    }
                }
            }
            .overlay { emptyState }
            .navigationTitle("Rechercher")
            .searchable(text: $query, prompt: "Mot, ou \"expression exacte\"")
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            // Recherche au fil de la frappe, avec un léger délai.
            .onAppear(perform: takePendingSearch)
            .onChange(of: store.pendingSearch) { _, _ in takePendingSearch() }
            .task(id: query + "|" + store.translationID) {
                try? await Task.sleep(for: .milliseconds(250))
                guard !Task.isCancelled else { return }
                runSearch()
            }
        }
    }

    private var resultsHeader: String {
        let name = store.currentTranslation?.name ?? ""
        let count = total > hits.count ? "\(hits.count) premiers sur \(total)" : "\(total)"
        return "\(count) résultat\(total > 1 ? "s" : "") — \(name)"
    }

    @ViewBuilder
    private var emptyState: some View {
        if query.trimmingCharacters(in: .whitespaces).isEmpty {
            ContentUnavailableView("Rechercher dans la Bible",
                                   systemImage: "text.magnifyingglass",
                                   description: Text("Les accents et majuscules sont ignorés. Mettez des guillemets pour une expression exacte."))
        } else if hits.isEmpty {
            ContentUnavailableView.search(text: query)
        }
    }

    /// Recherche lancée depuis l'accueil.
    private func takePendingSearch() {
        guard let pending = store.pendingSearch else { return }
        query = pending
        store.pendingSearch = nil
    }

    private func runSearch() {
        let result = store.search(query)
        hits = result.hits
        total = result.total
        terms = SearchQuery.terms(from: query)
    }
}
