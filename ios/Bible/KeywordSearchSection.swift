import SwiftUI

/// « Recherche par mots » dans la Torah ou le Coran, à partir d'une sélection biblique.
///
/// Les noms propres repérés dans la sélection (Moïse, Noé, Marie…) sont proposés
/// automatiquement et cherchés sous leur forme anglaise (Pickthall, JPS 1917).
/// L'utilisateur peut aussi saisir ses propres mots, dans la langue du texte choisi.
struct KeywordSearchSection: View {
    @Environment(BibleStore.self) private var store
    let corpus: Corpus
    let sourceText: String

    @State private var detected: [String] = []
    @State private var activeNames: Set<String> = []
    @State private var freeText = ""
    @State private var targetID = ""
    @State private var hits: [SearchHit] = []
    @State private var total = 0
    @State private var terms: [String] = []
    @State private var didSetUp = false

    private let limit = 50

    private var translations: [Translation] { store.translations(of: corpus) }
    private var target: Translation? { translations.first { $0.id == targetID } }

    /// Texte affiché en regard de chaque résultat (ex. l'arabe pour un résultat en anglais).
    private var companion: Translation? { translations.first { $0.id != targetID } }

    private var supportsNames: Bool {
        guard let target else { return false }
        return detected.contains { !store.nameForms($0, for: target).isEmpty }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Recherche par mots")

            if translations.count > 1 {
                Picker("Chercher dans", selection: $targetID) {
                    ForEach(translations) { t in
                        Text(t.name).tag(t.id)
                    }
                }
                .pickerStyle(.menu)
            }

            if !detected.isEmpty {
                if supportsNames {
                    Text("Noms repérés dans la sélection :")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(detected, id: \.self) { key in
                                Toggle(store.nameLabel(key), isOn: binding(for: key))
                                    .toggleStyle(.button)
                                    .buttonBorderShape(.capsule)
                                    .font(.footnote)
                            }
                        }
                    }
                } else {
                    Text("Les noms propres sont cherchés dans la traduction anglaise.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            TextField(placeholder, text: $freeText)
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .environment(\.layoutDirection, (target?.isRightToLeft ?? false) ? .rightToLeft : .leftToRight)

            results
        }
        .onAppear(perform: setUp)
        .task(id: "\(targetID)|\(freeText)|\(activeNames.sorted().joined(separator: ","))") {
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            run()
        }
    }

    @ViewBuilder
    private var results: some View {
        if hits.isEmpty {
            Text(emptyMessage)
                .font(.footnote)
                .foregroundStyle(.secondary)
        } else {
            Text(total > hits.count ? "\(hits.count) premiers résultats sur \(total)" : "\(total) résultat\(total > 1 ? "s" : "")")
                .font(.footnote)
                .foregroundStyle(.secondary)
            LazyVStack(alignment: .leading, spacing: 14) {
                ForEach(hits) { hit in
                    hitRow(hit)
                }
            }
        }
    }

    private func hitRow(_ hit: SearchHit) -> some View {
        let passage = Passage(bookCode: hit.bookCode, c1: hit.chapter, v1: hit.verse, c2: hit.chapter, v2: hit.verse)
        let rtl = target?.isRightToLeft ?? false
        return VStack(alignment: .leading, spacing: 4) {
            Text(store.reference(passage, corpus: corpus))
                .font(.subheadline.bold())
                .foregroundStyle(.tint)
            Text(SearchQuery.highlighted(hit.text, terms: terms))
                .font(rtl ? Font.title3 : Font.system(.body, design: .serif))
                .multilineTextAlignment(rtl ? .trailing : .leading)
                .frame(maxWidth: .infinity, alignment: rtl ? .trailing : .leading)
            if let companion,
               let other = store.verse(hit.chapter, hit.verse, book: hit.bookCode, in: companion) {
                Text(other.text)
                    .font(companion.isRightToLeft ? Font.body : Font.system(.callout, design: .serif))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(companion.isRightToLeft ? .trailing : .leading)
                    .frame(maxWidth: .infinity, alignment: companion.isRightToLeft ? .trailing : .leading)
            }
        }
        .textSelection(.enabled)
    }

    private var placeholder: String {
        switch target?.language {
        case "ar": "Mots en arabe…"
        case "he": "Mots en hébreu…"
        default: "Autres mots (en anglais)…"
        }
    }

    private var emptyMessage: String {
        let hasQuery = !freeText.trimmingCharacters(in: .whitespaces).isEmpty || (supportsNames && !activeNames.isEmpty)
        if hasQuery { return "Aucun résultat." }
        return detected.isEmpty
            ? "Aucun nom propre reconnu dans la sélection. Saisissez des mots à chercher."
            : "Activez un nom ou saisissez des mots à chercher."
    }

    private func binding(for key: String) -> Binding<Bool> {
        Binding(
            get: { activeNames.contains(key) },
            set: { isOn in
                if isOn { activeNames.insert(key) } else { activeNames.remove(key) }
            }
        )
    }

    private func setUp() {
        guard !didSetUp else { return }
        didSetUp = true
        detected = store.detectNames(in: sourceText)
        activeNames = Set(detected)
        // Par défaut : la traduction anglaise, où les noms propres peuvent être cherchés.
        targetID = (translations.first { $0.language == "en" } ?? translations.first)?.id ?? ""
    }

    private func run() {
        guard let target else { hits = []; total = 0; return }
        let fts: String?
        if !freeText.trimmingCharacters(in: .whitespaces).isEmpty {
            fts = SearchQuery.fts(from: freeText)
            terms = SearchQuery.terms(from: freeText)
        } else {
            let forms = detected.filter { activeNames.contains($0) }.flatMap { store.nameForms($0, for: target) }
            fts = SearchQuery.anyOf(forms)
            terms = forms
        }
        guard let fts else { hits = []; total = 0; return }
        let result = store.search(fts: fts, in: target.id, limit: limit)
        hits = result.hits
        total = result.total
    }
}
