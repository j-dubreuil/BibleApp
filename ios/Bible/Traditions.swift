import Foundation

/// Contenu de traditions.json : fiches sur les courants chrétiens et frise chronologique.
struct TraditionsData: Decodable {
    let categories: [TraditionCategory]
    let traditions: [Tradition]
    let timeline: [TimelineEvent]

    /// Chargé une fois depuis le bundle de l'app. `nil` si le fichier manque ou est invalide.
    static let bundled: TraditionsData? = {
        guard let url = Bundle.main.url(forResource: "traditions", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try? decoder.decode(TraditionsData.self, from: data)
    }()

    func traditions(in category: TraditionCategory) -> [Tradition] {
        traditions.filter { $0.category == category.id }
    }

    func tradition(id: String) -> Tradition? {
        traditions.first { $0.id == id }
    }
}

struct TraditionCategory: Decodable, Identifiable, Hashable {
    let id: String
    let title: String
    let intro: String

    var isDebated: Bool { id == "debattus" }
}

struct Tradition: Decodable, Identifiable, Hashable {
    let id: String
    let category: String
    let name: String
    let short: String
    let origin: String
    let organization: String
    let bible: TraditionBible
    let practices: [String]
    let distinctives: [String]
    let debate: TraditionDebate?
    let inApp: String
    let translationIds: [String]
    let presence: TraditionPresence
}

struct TraditionBible: Decodable, Hashable {
    let books: String
    let canon: String
    let translations: [String]
}

/// Pour les groupes dont l'appartenance au christianisme est débattue : les deux points de vue.
struct TraditionDebate: Decodable, Hashable {
    /// Comment le groupe se décrit lui-même (clé JSON « self »).
    let selfDescription: String
    /// Pourquoi la plupart des Églises ne le reconnaissent pas comme chrétien.
    let others: String

    enum CodingKeys: String, CodingKey {
        case selfDescription = "self"
        case others
    }
}

struct TraditionPresence: Decodable, Hashable {
    let figure: String
    let source: String
    let year: String
}

struct TimelineEvent: Decodable, Identifiable, Hashable {
    let year: Int
    let label: String
    let title: String
    let detail: String
    let kind: String
    let traditions: [String]
    /// « torah » (judaïsme) ou « coran » (islam) ; absent pour les événements du christianisme.
    let corpus: String?

    var id: String { "\(year)-\(title)" }

    var symbol: String {
        switch kind {
        case "separation": "arrow.triangle.branch"
        case "concile": "person.3"
        case "rapprochement": "arrow.triangle.merge"
        case "texte": "book.closed"
        case "evenement": "flag"
        default: "sparkle"
        }
    }

    var filter: TimelineFilter {
        switch corpus {
        case "torah": .torah
        case "coran": .quran
        default: .christianity
        }
    }
}

/// Filtre de la frise chronologique.
enum TimelineFilter: String, CaseIterable, Identifiable {
    case all, christianity, torah, quran
    var id: Self { self }
    var label: String {
        switch self {
        case .all: "Tout"
        case .christianity: "Christianisme"
        case .torah: "Judaïsme"
        case .quran: "Islam"
        }
    }
}

/// Destination de navigation vers une fiche.
struct TraditionRoute: Hashable {
    let id: String
}
