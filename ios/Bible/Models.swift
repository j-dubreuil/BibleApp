import Foundation

enum Corpus: String {
    case bible, torah, quran

    var title: String {
        switch self {
        case .bible: "Bible"
        case .torah: "Torah"
        case .quran: "Coran"
        }
    }
}

struct Translation: Identifiable, Hashable {
    let id: String          // "LSG", "WEB", "VUC", "HBO", "JPS", "QAR", "QPK"
    let corpus: Corpus
    let name: String
    let language: String    // "fr", "en", "la", "he", "ar"
    let isRightToLeft: Bool
    let usesHebrewVersification: Bool
    /// Psaumes numérotés selon la Bible grecque (Vulgate, Septante) et non selon l'hébreu.
    let usesGreekPsalms: Bool
    /// D'où vient cette traduction (ex. « Bible latine de l'Église catholique »).
    let tradition: String
    let license: String
}

enum Testament: String, CaseIterable {
    case old = "OT", new = "NT", appendix = "AP"

    var title: String {
        switch self {
        case .old: "Ancien Testament"
        case .new: "Nouveau Testament"
        case .appendix: "Appendice"
        }
    }
}

struct Book: Identifiable, Hashable {
    let code: String        // code USFM : "GEN", "JHN"…
    let name: String        // nom dans la langue de la traduction
    let testament: Testament
    let chapterCount: Int
    var id: String { code }

    static let torahBooks: Set<String> = ["GEN", "EXO", "LEV", "NUM", "DEU"]

    /// Livres reconnus par les catholiques et les orthodoxes, absents des Bibles protestantes.
    static let deuterocanonBooks: Set<String> = [
        "TOB", "JDT", "ESG", "WIS", "SIR", "BAR", "LJE", "DAG", "1MA", "2MA", "PS2", "MAN", "1ES", "2ES",
    ]

    var isDeuterocanonical: Bool { Self.deuterocanonBooks.contains(code) }
}

struct Verse: Identifiable, Hashable {
    let id: Int64
    let chapter: Int
    let number: Int
    let text: String
}

struct Position: Hashable, Codable {
    var bookCode: String
    var chapter: Int
}

/// Un passage : un livre, du verset (c1:v1) au verset (c2:v2) inclus.
struct Passage: Hashable {
    let bookCode: String
    let c1: Int, v1: Int
    let c2: Int, v2: Int

    init(bookCode: String, c1: Int, v1: Int, c2: Int, v2: Int) {
        self.bookCode = bookCode
        self.c1 = c1; self.v1 = v1; self.c2 = c2; self.v2 = v2
    }

    init(bookCode: String, chapter: Int, verses: ClosedRange<Int>) {
        self.init(bookCode: bookCode, c1: chapter, v1: verses.lowerBound, c2: chapter, v2: verses.upperBound)
    }

    var startKey: Int { c1 * 1000 + v1 }
    var endKey: Int { c2 * 1000 + v2 }

    func overlaps(_ other: Passage) -> Bool {
        bookCode == other.bookCode && startKey <= other.endKey && other.startKey <= endKey
    }

    func touches(chapter: Int) -> Bool { c1 <= chapter && chapter <= c2 }

    var isInTorah: Bool { Book.torahBooks.contains(bookCode) }

    /// "3:16", "3:16-18", "6:5-9:17"
    var numbers: String {
        if c1 == c2 {
            return v1 == v2 ? "\(c1):\(v1)" : "\(c1):\(v1)-\(v2)"
        }
        return "\(c1):\(v1)-\(c2):\(v2)"
    }
}

enum ParallelKind: String {
    case parallel, quote, divergence

    var label: String {
        switch self {
        case .parallel: "Récit commun"
        case .quote: "Citation"
        case .divergence: "Divergence"
        }
    }

    var symbol: String {
        switch self {
        case .parallel: "arrow.left.arrow.right"
        case .quote: "quote.opening"
        case .divergence: "arrow.triangle.branch"
        }
    }
}

/// Un thème de passages parallèles (voir parallels.json).
struct Parallel: Identifiable, Hashable {
    let id: String
    let kind: ParallelKind
    let theme: String
    let note: String
    /// Époque racontée par les passages (≠ époque de rédaction, voir TextContext).
    let period: String
    var bible: [Passage] = []
    var torah: [Passage] = []
    var quran: [Passage] = []

    func matches(_ selection: Passage) -> Bool {
        bible.contains { $0.overlaps(selection) }
    }

    /// Passages de la Torah à afficher : ceux indiqués explicitement,
    /// plus les passages bibliques qui sont eux-mêmes dans la Torah.
    var torahPassages: [Passage] {
        var result = torah
        for p in bible where p.isInTorah && !result.contains(p) {
            result.append(p)
        }
        return result
    }
}

struct SearchHit: Identifiable, Hashable {
    let id: Int64
    let bookCode: String
    let bookName: String
    let chapter: Int
    let verse: Int
    let text: String

    var reference: String { "\(bookName) \(chapter):\(verse)" }
}

struct ScrollRequest: Equatable {
    let id = UUID()
    let verse: Int
}

/// Ce que l'écran Comparer doit afficher : la sélection de l'utilisateur.
struct CompareRequest: Identifiable {
    let id = UUID()
    let passage: Passage
    let text: String
}

enum AppTab: Hashable {
    case home, read, search, parallels, traditions
}
