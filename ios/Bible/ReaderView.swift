import SwiftUI

struct ReaderView: View {
    @Environment(BibleStore.self) private var store
    @AppStorage("fontSize") private var fontSize: Double = 19
    @State private var showingBooks = false
    @State private var compareRequest: CompareRequest?
    @State private var openedParallel: Parallel?
    @State private var showingCanonInfo = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    // VStack (et non LazyVStack) : un chapitre est court, et le
                    // défilement vers un verset précis est ainsi fiable.
                    VStack(alignment: .leading, spacing: 12) {
                        Text(store.title)
                            .font(.system(.largeTitle, design: .serif).bold())
                            .id(0)

                        parallelChips

                        if let note = store.psalmNumberingNote {
                            Button {
                                showingCanonInfo = true
                            } label: {
                                Label(note, systemImage: "number")
                                    .font(.footnote)
                                    .multilineTextAlignment(.leading)
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.secondary)
                        }

                        if store.selectedVerses.isEmpty {
                            Text("Touchez des versets pour les sélectionner et voir les récits en commun avec la Torah et le Coran.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }

                        ForEach(store.verses) { verse in
                            VerseRow(verse: verse,
                                     fontSize: fontSize,
                                     isHighlighted: verse.number == store.highlightedVerse,
                                     isSelected: store.selectedVerses.contains(verse.number),
                                     reference: "\(store.title):\(verse.number) (\(store.translationID))")
                                .id(verse.number)
                                .onTapGesture { store.toggleSelection(verse.number) }
                        }

                        chapterNavigation
                            .padding(.top, 24)
                    }
                    .padding()
                }
                .onChange(of: store.scrollRequest) { _, request in
                    guard let request else { return }
                    withAnimation {
                        proxy.scrollTo(request.verse == 1 ? 0 : request.verse, anchor: .top)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let selection = store.selection {
                    selectionBar(selection)
                }
            }
            .navigationTitle(store.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .sheet(isPresented: $showingBooks) {
                BookListView { code, chapter in
                    store.go(to: code, chapter: chapter)
                    showingBooks = false
                }
            }
            .sheet(item: $compareRequest) { request in
                CompareView(request: request)
            }
            .sheet(isPresented: $showingCanonInfo) {
                NavigationStack {
                    CanonInfoView()
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Fermer") { showingCanonInfo = false }
                            }
                        }
                }
            }
            .sheet(item: $openedParallel) { parallel in
                NavigationStack {
                    ParallelDetailView(parallel: parallel)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Fermer") { openedParallel = nil }
                            }
                        }
                }
            }
        }
    }

    /// Thèmes parallèles qui concernent le chapitre affiché.
    @ViewBuilder
    private var parallelChips: some View {
        let parallels = store.parallelsInCurrentChapter
        if !parallels.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(parallels) { parallel in
                        Button {
                            openedParallel = parallel
                        } label: {
                            Label(parallel.theme, systemImage: parallel.kind.symbol)
                                .font(.footnote)
                        }
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                    }
                }
            }
        }
    }

    private func selectionBar(_ selection: Passage) -> some View {
        HStack(spacing: 12) {
            Text(store.reference(selection, corpus: .bible))
                .font(.subheadline.bold())
                .lineLimit(1)
            Spacer()
            Button {
                UIPasteboard.general.string = "« \(store.selectionText) » — \(store.reference(selection, corpus: .bible)) (\(store.translationID))"
                store.selectedVerses = []
            } label: {
                Image(systemName: "doc.on.doc")
            }
            .accessibilityLabel("Copier")
            Button {
                compareRequest = store.compareRequestForSelection()
            } label: {
                Label("Récits communs", systemImage: "arrow.left.arrow.right")
            }
            .buttonStyle(.borderedProminent)
            Button {
                store.selectedVerses = []
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .accessibilityLabel("Annuler la sélection")
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private var chapterNavigation: some View {
        HStack {
            Button {
                store.goToPreviousChapter()
            } label: {
                Label("Précédent", systemImage: "chevron.left")
            }
            .disabled(!store.hasPreviousChapter)

            Spacer()

            Button {
                store.goToNextChapter()
            } label: {
                Label("Suivant", systemImage: "chevron.right")
                    .labelStyle(TrailingIconLabelStyle())
            }
            .disabled(!store.hasNextChapter)
        }
        .buttonStyle(.bordered)
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                showingBooks = true
            } label: {
                Label("Livres", systemImage: "list.bullet")
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Section("Traduction") {
                    ForEach(store.bibleTranslations) { translation in
                        // Dans un menu iOS, le second texte s'affiche en sous-titre.
                        Button {
                            store.selectTranslation(translation.id)
                        } label: {
                            if translation.id == store.translationID {
                                Image(systemName: "checkmark")
                            }
                            Text(translation.name)
                            Text(translation.tradition)
                        }
                    }
                }
                Section("Taille du texte") {
                    Button("Agrandir", systemImage: "textformat.size.larger") {
                        fontSize = min(fontSize + 2, 34)
                    }
                    Button("Réduire", systemImage: "textformat.size.smaller") {
                        fontSize = max(fontSize - 2, 13)
                    }
                }
            } label: {
                Text(store.translationID)
                    .font(.subheadline.bold())
            }
        }
    }
}

struct VerseRow: View {
    let verse: Verse
    let fontSize: Double
    let isHighlighted: Bool
    var isSelected: Bool = false
    let reference: String

    var body: some View {
        Text(attributedText)
            .lineSpacing(fontSize * 0.3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 2)
            .padding(.horizontal, isSelected ? 4 : 0)
            .background(background, in: RoundedRectangle(cornerRadius: 6))
            .contentShape(Rectangle())
            .contextMenu {
                Button("Copier le verset", systemImage: "doc.on.doc") {
                    UIPasteboard.general.string = "« \(verse.text) » — \(reference)"
                }
                ShareLink(item: "« \(verse.text) » — \(reference)")
            }
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var background: Color {
        if isSelected { return Color.accentColor.opacity(0.18) }
        if isHighlighted { return Color.yellow.opacity(0.25) }
        return .clear
    }

    private var attributedText: AttributedString {
        var number = AttributedString("\(verse.number) ")
        number.font = .system(size: fontSize * 0.6, weight: .semibold)
        number.foregroundColor = .secondary
        number.baselineOffset = fontSize * 0.3

        var body = AttributedString(verse.text)
        body.font = .system(size: fontSize, design: .serif)
        return number + body
    }
}

private struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.title
            configuration.icon
        }
    }
}
