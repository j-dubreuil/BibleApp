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
                    VStack(spacing: 0) {
                        chapterHeader
                            .id(0)

                        VStack(alignment: .leading, spacing: 12) {
                            parallelChips

                            if let note = store.psalmNumberingNote {
                                Button {
                                    showingCanonInfo = true
                                } label: {
                                    Label(note, systemImage: "number")
                                        .font(.footnote)
                                        .multilineTextAlignment(.leading)
                                        .padding(10)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(Theme.gold.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
                                }
                                .buttonStyle(.plain)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                ForEach(Array(store.verses.enumerated()), id: \.element.id) { index, verse in
                                    VerseRow(verse: verse,
                                             fontSize: fontSize,
                                             isHighlighted: verse.number == store.highlightedVerse,
                                             isSelected: store.selectedVerses.contains(verse.number),
                                             isFirst: index == 0,
                                             reference: "\(store.title):\(verse.number) (\(store.translationID))")
                                        .id(verse.number)
                                        .onTapGesture { store.toggleSelection(verse.number) }
                                }
                            }

                            if store.selectedVerses.isEmpty {
                                Divider().padding(.top, 8)
                                Text("Touchez des versets pour les sélectionner : vous verrez les récits que la Torah et le Coran partagent avec eux.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(18)
                        .background(Theme.vellum, in: RoundedRectangle(cornerRadius: 14))
                        .shadow(color: Theme.lapisDeep.opacity(0.15), radius: 14, y: 10)
                        .padding(.horizontal)
                        .padding(.top, -24)

                        chapterNavigation
                            .padding()
                    }
                }
                .background(Theme.mist)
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

    /// Ouverture du chapitre : nom du livre, grand numéro, traduction, sur un bandeau lapis.
    private var chapterHeader: some View {
        VStack(spacing: 4) {
            Button {
                showingBooks = true
            } label: {
                Text(store.currentBook?.name ?? "")
                    .font(Theme.serif(24).italic())
                    .foregroundStyle(Theme.goldLight)
            }
            .buttonStyle(.plain)
            Text("\(store.position.chapter)")
                .font(Theme.serif(80))
                .foregroundStyle(Theme.onLapis)
                .accessibilityLabel("Chapitre \(store.position.chapter)")
            Text(store.currentTranslation?.name ?? "")
                .font(.footnote)
                .foregroundStyle(Theme.onLapis.opacity(0.75))
            Rectangle()
                .fill(Theme.gold)
                .frame(width: 72, height: 2)
                .padding(.top, 14)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 14)
        .padding(.bottom, 50)
        .background(LinearGradient(colors: [Theme.lapis, Theme.lapisDeep], startPoint: .top, endPoint: .bottom))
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
            .tint(Theme.gold)
            .foregroundStyle(Color(light: 0x1B1608, dark: 0x1B1608))
            Button {
                store.selectedVerses = []
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(Theme.onLapis.opacity(0.7))
            }
            .accessibilityLabel("Annuler la sélection")
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .foregroundStyle(Theme.onLapis)
        .tint(Theme.goldLight)
        .background(Theme.lapisDeep)
    }

    private var chapterNavigation: some View {
        HStack(spacing: 10) {
            if let previous = store.previousPosition {
                chapterLink("Chapitre précédent", store.positionTitle(previous), alignment: .leading) {
                    store.goToPreviousChapter()
                }
            } else {
                Spacer().frame(maxWidth: .infinity)
            }
            if let next = store.nextPosition {
                chapterLink("Chapitre suivant", store.positionTitle(next), alignment: .trailing) {
                    store.goToNextChapter()
                }
            } else {
                Spacer().frame(maxWidth: .infinity)
            }
        }
    }

    private func chapterLink(_ label: String, _ title: String, alignment: HorizontalAlignment,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: alignment, spacing: 2) {
                Text(label).font(.footnote).foregroundStyle(.secondary)
                Text(title).font(Theme.serif(19)).foregroundStyle(Theme.accent)
            }
            .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
            .padding(14)
            .background(Theme.vellum, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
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
                Text(store.currentTranslation.map(store.languageBadge) ?? "")
                    .font(.subheadline.bold())
                    .accessibilityLabel("Traduction : \(store.currentTranslation?.name ?? "")")
            }
        }
    }
}

struct VerseRow: View {
    let verse: Verse
    let fontSize: Double
    let isHighlighted: Bool
    var isSelected: Bool = false
    /// Premier verset du chapitre : numéro masqué, grande initiale dorée.
    var isFirst: Bool = false
    let reference: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            // Numéro en rouge dans la marge, comme les repères des copistes.
            Text("\(verse.number)")
                .font(.system(size: fontSize * 0.62, weight: .semibold).monospacedDigit())
                .foregroundStyle(isSelected ? Color.primary : Theme.rubric)
                .frame(width: fontSize * 1.7, alignment: .trailing)
                .padding(.trailing, fontSize * 0.45)
                .opacity(isFirst ? 0 : 1)
                .accessibilityLabel("Verset \(verse.number)")
            Group {
                if isFirst {
                    textWithInitial(verse.text, size: fontSize, initialColor: Theme.gold)
                } else {
                    Text(verse.text).font(Theme.serif(fontSize))
                }
            }
            .lineSpacing(fontSize * 0.3)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 3)
        .padding(.trailing, 6)
        .background(background, in: RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
        .contextMenu {
            Button("Copier le verset", systemImage: "doc.on.doc") {
                UIPasteboard.general.string = "« \(verse.text) » — \(reference)"
            }
            ShareLink(item: "« \(verse.text) » — \(reference)")
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var background: Color {
        if isSelected { return Color(light: 0xFBEEC2, dark: 0x3A3418) }
        if isHighlighted { return Color(light: 0xF6D97A, dark: 0x5E4C12).opacity(0.6) }
        return .clear
    }
}
