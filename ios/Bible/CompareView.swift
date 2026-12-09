import SwiftUI

/// « Récits en commun » : rapproche une sélection de versets de la Torah et du Coran,
/// par personnages et récits partagés (pas de correspondance verset à verset).
struct CompareView: View {
    @Environment(BibleStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("sharedStoriesIntroSeen") private var introSeen = false
    @State private var showingIntro = false
    let request: CompareRequest
    @State private var corpus: Corpus

    init(request: CompareRequest) {
        self.request = request
        // Torah par défaut pour Genèse–Deutéronome, Coran sinon.
        _corpus = State(initialValue: request.passage.isInTorah ? .torah : .quran)
    }

    private var matching: [Parallel] { store.parallels(matching: request.passage) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let current = store.currentTranslation {
                        PassageCard(passage: request.passage, corpus: .bible, translations: [current])
                    }

                    Picker("Voir dans", selection: $corpus) {
                        Text("Torah").tag(Corpus.torah)
                        Text("Coran").tag(Corpus.quran)
                    }
                    .pickerStyle(.segmented)

                    ContextBox(writings: writings)

                    switch corpus {
                    case .torah: torahContent
                    default: quranContent
                    }
                }
                .padding()
            }
            .navigationTitle("Récits en commun")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    SharedStoriesInfoButton()
                }
            }
            .onAppear {
                // L'explication s'affiche d'elle-même la première fois.
                if !introSeen {
                    introSeen = true
                    showingIntro = true
                }
            }
            .sheet(isPresented: $showingIntro) {
                SharedStoriesIntroView()
            }
        }
    }

    /// Époques de rédaction : le livre sélectionné et le texte affiché (Torah ou Coran).
    private var writings: [String] {
        TextContext.unique([
            TextContext.writing(corpus: .bible, bookCode: request.passage.bookCode),
            corpus == .torah ? TextContext.torah : TextContext.quran,
        ])
    }

    // MARK: - Torah

    @ViewBuilder
    private var torahContent: some View {
        let translations = store.translations(of: .torah)
        let linked = matching.filter { !$0.torahPassages.isEmpty }

        if translations.isEmpty {
            Text("Aucun texte de la Torah n'est installé dans la base.")
                .foregroundStyle(.secondary)
        } else {
            if request.passage.isInTorah {
                SectionTitle(title: "Même passage dans la Torah")
                PassageCard(passage: request.passage, corpus: .torah, translations: translations)
            }

            ForEach(linked) { parallel in
                let passages = parallel.torahPassages.filter { !$0.overlaps(request.passage) }
                if !passages.isEmpty {
                    ParallelHeader(parallel: parallel)
                    ForEach(passages, id: \.self) { passage in
                        PassageCard(passage: passage, corpus: .torah, translations: translations)
                    }
                }
            }

            if !request.passage.isInTorah && linked.isEmpty {
                Text("Aucun passage de la Torah n'est répertorié pour cette sélection.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            KeywordSearchSection(corpus: .torah, sourceText: request.text)
                .id("torah")
        }
    }

    // MARK: - Coran

    @ViewBuilder
    private var quranContent: some View {
        let translations = store.translations(of: .quran)
        let linked = matching.filter { !$0.quran.isEmpty }

        if translations.isEmpty {
            Text("Aucun texte du Coran n'est installé dans la base.")
                .foregroundStyle(.secondary)
        } else {
            if linked.isEmpty {
                Text("Aucun passage parallèle n'est répertorié pour cette sélection. Vous pouvez chercher des mots ci-dessous.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            ForEach(linked) { parallel in
                ParallelHeader(parallel: parallel)
                ForEach(parallel.quran, id: \.self) { passage in
                    PassageCard(passage: passage, corpus: .quran, translations: translations)
                }
            }

            KeywordSearchSection(corpus: .quran, sourceText: request.text)
                .id("quran")
        }
    }
}
