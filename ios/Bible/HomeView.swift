import SwiftUI

/// Page d'accueil : verset du jour, reprise de la lecture, recherche, récit commun du jour, découvertes.
struct HomeView: View {
    @Environment(BibleStore.self) private var store
    @State private var query = ""
    @State private var showingIntro = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    dailyVerse
                    VStack(alignment: .leading, spacing: 22) {
                        resumeCard
                            .padding(.top, -16)
                        searchField
                        sharedStoryOfDay
                        discover
                        NavigationLink("Sources et licences des textes") { SourcesView() }
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 24)
                }
            }
            .background(Theme.mist)
            .navigationTitle("Bible")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: Parallel.self) { ParallelDetailView(parallel: $0) }
            .navigationDestination(for: TraditionRoute.self) { route in
                if let tradition = TraditionsData.bundled?.tradition(id: route.id) {
                    TraditionDetailView(tradition: tradition)
                }
            }
            .sheet(isPresented: $showingIntro) { SharedStoriesIntroView() }
        }
    }

    // MARK: - Verset du jour

    @ViewBuilder
    private var dailyVerse: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "fr_FR"))).capitalizedFirst)
                .font(Theme.serif(19).italic())
                .foregroundStyle(Theme.goldLight)
                .frame(maxWidth: .infinity)

            if let verse = store.verseOfDay() {
                textWithInitial(verse.text, size: 23, initialColor: Theme.goldLight)
                    .foregroundStyle(Theme.onLapis)
                    .lineSpacing(5)
                    .accessibilityLabel(verse.text)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(verse.reference)
                        .font(Theme.serif(17, weight: .semibold))
                        .foregroundStyle(Theme.goldLight)
                    Text(store.currentTranslation?.name ?? "")
                        .font(.footnote)
                        .foregroundStyle(Theme.onLapis.opacity(0.7))
                }
                let quote = "« \(verse.text) » — \(verse.reference) (\(store.translationID))"
                HStack(spacing: 16) {
                    Button("Lire le chapitre") {
                        store.go(to: verse.bookCode, chapter: verse.chapter, verse: verse.verse)
                        store.selectedTab = .read
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .tint(Theme.gold)
                    .foregroundStyle(Color(light: 0x1B1608, dark: 0x1B1608))
                    Button {
                        UIPasteboard.general.string = quote
                    } label: {
                        Image(systemName: "doc.on.doc")
                    }
                    .accessibilityLabel("Copier le verset")
                    ShareLink(item: quote) {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Partager le verset")
                }
                .tint(Theme.goldLight)
            } else {
                Text("Aucun verset disponible dans cette traduction.")
                    .foregroundStyle(Theme.onLapis)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 20)
        .padding(.bottom, 36)
        .background(LinearGradient(colors: [Theme.lapis, Theme.lapisDeep], startPoint: .top, endPoint: .bottom))
    }

    // MARK: - Sections

    private var resumeCard: some View {
        Button {
            store.selectedTab = .read
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "book")
                    .font(.title3)
                    .foregroundStyle(Theme.goldLight)
                    .frame(width: 44, height: 44)
                    .background(Theme.lapis, in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Reprendre la lecture").font(.footnote).foregroundStyle(.secondary)
                    Text(store.title).font(Theme.serif(21, weight: .semibold)).foregroundStyle(Theme.accent)
                    Text(store.currentTranslation?.name ?? "").font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(Theme.vellum, in: RoundedRectangle(cornerRadius: 14))
            .shadow(color: Theme.lapisDeep.opacity(0.18), radius: 12, y: 8)
        }
        .buttonStyle(.plain)
    }

    private var searchField: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Chercher dans la Bible")
            HStack {
                TextField("Un mot, ou \"une expression\"", text: $query)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit(search)
                Button(action: search) {
                    Image(systemName: "magnifyingglass")
                }
                .accessibilityLabel("Rechercher")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Theme.vellum, in: Capsule())
            .overlay(Capsule().stroke(Color.secondary.opacity(0.25)))
        }
    }

    @ViewBuilder
    private var sharedStoryOfDay: some View {
        if let parallel = store.parallelOfDay() {
            VStack(alignment: .leading, spacing: 8) {
                sectionTitle("Récit commun du jour")
                NavigationLink(value: parallel) {
                    HStack(spacing: 0) {
                        Rectangle().fill(Theme.kindColor(parallel.kind)).frame(width: 4)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(parallel.theme)
                                .font(Theme.serif(22, weight: .semibold))
                                .foregroundStyle(.primary)
                            if !parallel.period.isEmpty {
                                Text(parallel.period)
                                    .font(Theme.serif(16).italic())
                                    .foregroundStyle(.secondary)
                            }
                            HStack(spacing: 6) {
                                Text(parallel.kind.label)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.kindColor(parallel.kind))
                                ForEach(sources(of: parallel), id: \.self) { label in
                                    Text(label)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 7)
                                        .background(Theme.mist, in: Capsule())
                                }
                            }
                        }
                        .multilineTextAlignment(.leading)
                        .padding(16)
                        Spacer(minLength: 0)
                    }
                    .background(Theme.vellum)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                Button("Voir les \(store.parallels.count) récits communs") {
                    store.selectedTab = .parallels
                }
                .font(.subheadline.weight(.medium))
            }
        }
    }

    private var discover: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Découvrir")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                Button {
                    store.selectedTab = .traditions
                } label: {
                    discoverCard("building.columns", "Traditions chrétiennes",
                                 "\(TraditionsData.bundled?.traditions.count ?? 0) courants présentés de la même façon")
                }
                if let data = TraditionsData.bundled {
                    NavigationLink {
                        ChronologyView(data: data).navigationTitle("Frise chronologique")
                    } label: {
                        discoverCard("calendar", "Frise chronologique", "Christianisme, judaïsme et islam : textes et séparations")
                    }
                }
                NavigationLink {
                    CanonInfoView().navigationTitle("Les canons de la Bible")
                } label: {
                    discoverCard("books.vertical", "66, 73 ou 81 livres ?", "Pourquoi les Bibles diffèrent")
                }
                Button {
                    showingIntro = true
                } label: {
                    discoverCard("info.circle", "Bible, Torah et Coran",
                                 "Ce que l'app rapproche, et ce qu'elle ne prétend pas faire")
                }
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Éléments

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(Theme.serif(19, weight: .semibold))
            .foregroundStyle(Theme.rubric)
            .padding(.horizontal, 4)
    }

    private func discoverCard(_ symbol: String, _ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(Theme.gold)
                .padding(.bottom, 4)
            Text(title)
                .font(Theme.serif(17, weight: .semibold))
                .foregroundStyle(.primary)
            Text(detail)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
        .padding(14)
        .background(Theme.vellum, in: RoundedRectangle(cornerRadius: 14))
    }

    private func sources(of parallel: Parallel) -> [String] {
        var list: [String] = []
        if !parallel.bible.isEmpty { list.append("Bible") }
        if !parallel.torahPassages.isEmpty { list.append("Torah") }
        if !parallel.quran.isEmpty { list.append("Coran") }
        return list
    }

    private func search() {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        store.pendingSearch = text
        store.selectedTab = .search
    }
}

private extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
