import SwiftUI

/// Onglet « Récits communs » : personnages et récits partagés par la Bible, la Torah et le Coran.
struct ParallelsListView: View {
    @Environment(BibleStore.self) private var store
    @State private var filter = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(filtered) { parallel in
                        NavigationLink(value: parallel) {
                            VStack(alignment: .leading, spacing: 4) {
                                Label(parallel.theme, systemImage: parallel.kind.symbol)
                                Text(summary(parallel))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("Des textes d'époques différentes qui partagent des personnages et des récits.")
                        .textCase(nil)
                } footer: {
                    Text("Rapprochements proposés à titre d'étude. Chaque tradition lit et interprète ces textes à sa manière.")
                }

                Section {
                    NavigationLink("Sources et licences des textes") {
                        SourcesView()
                    }
                }
            }
            .navigationTitle("Récits communs")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    SharedStoriesInfoButton()
                }
            }
            .searchable(text: $filter, prompt: "Filtrer les thèmes")
            .navigationDestination(for: Parallel.self) { parallel in
                ParallelDetailView(parallel: parallel)
            }
        }
    }

    private var filtered: [Parallel] {
        let query = filter.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return store.parallels }
        return store.parallels.filter {
            $0.theme.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    private func summary(_ parallel: Parallel) -> String {
        var parts: [String] = []
        if let bible = parallel.bible.first { parts.append(store.reference(bible, corpus: .bible)) }
        if let quran = parallel.quran.first { parts.append("Coran \(quran.numbers)") }
        return parts.joined(separator: " · ")
    }
}

/// Détail d'un thème : passages de la Bible, de la Torah et du Coran.
struct ParallelDetailView: View {
    @Environment(BibleStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let parallel: Parallel

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                ParallelHeader(parallel: parallel)

                ContextBox(writings: TextContext.writings(
                    for: parallel,
                    showTorah: !store.translations(of: .torah).isEmpty,
                    showQuran: !store.translations(of: .quran).isEmpty))

                if let current = store.currentTranslation {
                    SectionTitle(title: "Bible")
                    ForEach(parallel.bible, id: \.self) { passage in
                        VStack(alignment: .trailing, spacing: 6) {
                            PassageCard(passage: passage, corpus: .bible, translations: [current])
                            Button("Lire dans la Bible", systemImage: "book") {
                                store.go(to: passage.bookCode, chapter: passage.c1, verse: passage.v1)
                                store.selectedTab = .read
                                dismiss()
                            }
                            .font(.footnote)
                        }
                    }
                }

                let torah = store.translations(of: .torah)
                if !torah.isEmpty && !parallel.torahPassages.isEmpty {
                    SectionTitle(title: "Torah")
                    ForEach(parallel.torahPassages, id: \.self) { passage in
                        PassageCard(passage: passage, corpus: .torah, translations: torah)
                    }
                }

                let quran = store.translations(of: .quran)
                if !quran.isEmpty && !parallel.quran.isEmpty {
                    SectionTitle(title: "Coran")
                    ForEach(parallel.quran, id: \.self) { passage in
                        PassageCard(passage: passage, corpus: .quran, translations: quran)
                    }
                }
            }
            .padding()
        }
        .navigationTitle(parallel.theme)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Mentions des sources, requises notamment par la licence du texte coranique Tanzil.
struct SourcesView: View {
    @Environment(BibleStore.self) private var store

    var body: some View {
        List {
            ForEach([Corpus.bible, .torah, .quran], id: \.self) { corpus in
                let translations = store.translations(of: corpus)
                if !translations.isEmpty {
                    Section(corpus.title) {
                        ForEach(translations) { t in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(t.name).font(.body.bold())
                                if !t.tradition.isEmpty {
                                    Text(t.tradition).font(.footnote)
                                }
                                Text(t.license).font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            Section("Liens") {
                Link("eBible.org", destination: URL(string: "https://ebible.org")!)
                Link("Tanzil Project — tanzil.net", destination: URL(string: "https://tanzil.net")!)
            }
        }
        .navigationTitle("Sources et licences")
    }
}
