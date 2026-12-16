import SwiftUI

/// Onglet « Traditions » : les courants chrétiens, une frise et l'explication des canons.
struct TraditionsView: View {
    private let data = TraditionsData.bundled

    var body: some View {
        NavigationStack {
            Group {
                if let data {
                    List {
                        Section("Repères") {
                            NavigationLink {
                                ChronologyView(data: data)
                            } label: {
                                Label("Frise chronologique", systemImage: "calendar")
                            }
                            NavigationLink {
                                CanonInfoView()
                            } label: {
                                Label("Pourquoi certaines Bibles ont plus de livres ?", systemImage: "books.vertical")
                            }
                        }

                        ForEach(data.categories) { category in
                            Section {
                                ForEach(data.traditions(in: category)) { tradition in
                                    NavigationLink(value: TraditionRoute(id: tradition.id)) {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(tradition.name)
                                            Text(tradition.presence.figure)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            } header: {
                                Text(category.title)
                            } footer: {
                                Text(category.intro)
                            }
                        }

                        Section {
                        } footer: {
                            Text("Chaque courant est décrit comme il se présente lui-même, sur le même modèle et sans classement. Les chiffres sont ceux des sources indiquées, à la date indiquée.")
                        }
                    }
                    .navigationDestination(for: TraditionRoute.self) { route in
                        if let tradition = data.tradition(id: route.id) {
                            TraditionDetailView(tradition: tradition)
                        }
                    }
                } else {
                    ContentUnavailableView("Fiches indisponibles",
                                           systemImage: "exclamationmark.triangle",
                                           description: Text("Le fichier traditions.json est absent de l'app."))
                }
            }
            .navigationTitle("Traditions chrétiennes")
        }
    }
}

// MARK: - Fiche

struct TraditionDetailView: View {
    @Environment(BibleStore.self) private var store
    let tradition: Tradition

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(tradition.short)
                    .font(.title3)

                if let debate = tradition.debate {
                    DebateBox(debate: debate)
                }

                InfoBlock(title: "Origine", symbol: "clock.arrow.circlepath") {
                    Text(tradition.origin)
                }
                InfoBlock(title: "Organisation", symbol: "person.3") {
                    Text(tradition.organization)
                }
                InfoBlock(title: "La Bible", symbol: "book") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(tradition.bible.books).bold()
                        Text(tradition.bible.canon)
                        Bullets(items: tradition.bible.translations)
                    }
                }
                InfoBlock(title: "Pratiques", symbol: "hands.sparkles") {
                    Bullets(items: tradition.practices)
                }
                InfoBlock(title: "Points distinctifs", symbol: "sparkle") {
                    Bullets(items: tradition.distinctives)
                }

                if !tradition.inApp.isEmpty || !linkedTranslations.isEmpty {
                    InfoBlock(title: "Dans l'app", symbol: "iphone") {
                        VStack(alignment: .leading, spacing: 8) {
                            if !tradition.inApp.isEmpty {
                                Text(tradition.inApp)
                            }
                            ForEach(linkedTranslations) { translation in
                                Button("Lire dans : \(translation.name)", systemImage: "book") {
                                    store.selectTranslation(translation.id)
                                    store.selectedTab = .read
                                }
                            }
                        }
                    }
                }

                InfoBlock(title: "Présence aujourd'hui", symbol: "globe") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(tradition.presence.figure)
                        Text("Source : \(tradition.presence.source) (\(tradition.presence.year))")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(tradition.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var linkedTranslations: [Translation] {
        tradition.translationIds.compactMap { id in store.bibleTranslations.first { $0.id == id } }
    }
}

/// Les deux points de vue, côte à côte, pour les groupes dont l'appartenance au christianisme est débattue.
private struct DebateBox: View {
    let debate: TraditionDebate

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Appartenance au christianisme débattue", systemImage: "scale.3d")
                .font(.subheadline.bold())
            VStack(alignment: .leading, spacing: 4) {
                Text("Comment ils se présentent").font(.caption.bold())
                Text(debate.selfDescription).font(.callout)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Pourquoi la plupart des Églises ne les reconnaissent pas comme chrétiens").font(.caption.bold())
                Text(debate.others).font(.callout)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct InfoBlock<Content: View>: View {
    let title: String
    let symbol: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.headline)
            content
                .font(.body)
        }
    }
}

private struct Bullets: View {
    let items: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("•")
                    Text(item)
                }
            }
        }
    }
}

// MARK: - Frise

/// (Nommée ainsi pour ne pas entrer en conflit avec TimelineView de SwiftUI.)
struct ChronologyView: View {
    let data: TraditionsData
    @State private var filter: TimelineFilter = .all

    private var events: [TimelineEvent] {
        filter == .all ? data.timeline : data.timeline.filter { $0.filter == filter }
    }

    var body: some View {
        List {
            Section {
                Picker("Afficher", selection: $filter) {
                    ForEach(TimelineFilter.allCases) { Text($0.label).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowSeparator(.hidden)
            }
            ForEach(events) { event in
                HStack(alignment: .top, spacing: 12) {
                    // « J.-C. » ne doit pas être coupé au trait d'union
                    Text(event.label.replacingOccurrences(of: "J.-C.", with: "J.\u{2011}C."))
                        .font(.subheadline.monospacedDigit().bold())
                        .foregroundStyle(Theme.rubric)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 86, alignment: .trailing)
                    Image(systemName: event.symbol)
                        .foregroundStyle(Theme.gold)
                        .frame(width: 20)
                    VStack(alignment: .leading, spacing: 6) {
                        if event.filter != .christianity {
                            Text(event.filter.label)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Theme.mist, in: Capsule())
                        }
                        Text(event.title).font(Theme.serif(18, weight: .semibold))
                        Text(event.detail).font(.callout).foregroundStyle(.secondary)
                        if !event.traditions.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack {
                                    ForEach(event.traditions, id: \.self) { id in
                                        if let tradition = data.tradition(id: id) {
                                            NavigationLink(value: TraditionRoute(id: id)) {
                                                Text(tradition.name).font(.caption)
                                            }
                                            .buttonStyle(.bordered)
                                            .buttonBorderShape(.capsule)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
        .listStyle(.plain)
        .navigationTitle("Frise chronologique")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Canons

/// Pourquoi les Bibles n'ont pas toutes le même nombre de livres, ni la même numérotation des Psaumes.
struct CanonInfoView: View {
    var body: some View {
        List {
            Section {
                Text("Les chrétiens s'accordent sur les 27 livres du Nouveau Testament. Ils diffèrent sur l'Ancien Testament, selon qu'ils suivent la Bible hébraïque ou la Bible grecque (la Septante), qui contient quelques livres de plus.")
            }

            Section("Le nombre de livres") {
                CanonRow(title: "Protestants : 66 livres",
                         text: "L'Ancien Testament reprend le contenu de la Bible hébraïque. Les livres en plus de la Bible grecque sont appelés « apocryphes » : Luther les plaçait à part, et les anglicans les lisent pour l'exemple de vie, sans en tirer de doctrine.")
                CanonRow(title: "Catholiques : 73 livres",
                         text: "S'y ajoutent les livres « deutérocanoniques » : Tobie, Judith, 1 et 2 Maccabées, Sagesse, Siracide, Baruch, et des passages grecs d'Esther et de Daniel. Liste fixée au concile de Trente en 1546.")
                CanonRow(title: "Orthodoxes : un peu plus",
                         text: "En plus des livres catholiques : 3 Esdras, 3 Maccabées, la Prière de Manassé et le Psaume 151, selon les Églises.")
                CanonRow(title: "Église éthiopienne : 81 livres",
                         text: "Le canon le plus large, avec notamment le Livre d'Hénoch et le Livre des Jubilés.")
            }

            Section("Dans l'app") {
                Text("La Vulgate contient les livres deutérocanoniques, et en appendice la Prière de Manassé et deux livres d'Esdras. La Louis Segond n'en contient aucun. Selon l'édition téléchargée, la World English Bible peut les inclure. Dans la liste des livres, ils portent l'étiquette « Deutérocanonique ».")
            }

            Section("La numérotation des Psaumes") {
                Text("La Bible grecque, la Vulgate et la liturgie orthodoxe regroupent certains psaumes autrement que la Bible hébraïque. Du Psaume 10 au Psaume 147, le numéro grec est en général inférieur d'un au numéro hébreu.")
                CanonRow(title: "Exemple", text: "« Le Seigneur est mon berger » : Psaume 22 dans la Vulgate, Psaume 23 dans la Louis Segond.")
                CanonRow(title: "Regroupements", text: "Le Psaume 9 grec réunit les Psaumes 9 et 10 hébreux, et le Psaume 113 grec les Psaumes 114 et 115. À l'inverse, le Psaume 116 hébreu est partagé en deux (114 et 115 grecs), comme le Psaume 147 (146 et 147 grecs).")
                Text("Dans le lecteur, chaque psaume concerné indique son numéro dans l'autre numérotation.")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Les canons de la Bible")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct CanonRow: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.subheadline.bold())
            Text(text).font(.callout)
        }
        .padding(.vertical, 2)
    }
}
