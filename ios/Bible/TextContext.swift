import Foundation

/// Quand chaque texte a été mis par écrit.
///
/// Les dates sont des estimations largement admises par les historiens ; la
/// tradition de chaque religion est mentionnée quand elle diffère. Formulations
/// volontairement prudentes et neutres : à faire relire avant publication.
enum TextContext {

    static let torah = "Torah : attribuée à Moïse par la tradition ; selon les historiens, mise par écrit progressivement, sous sa forme finale vers les VIe-Ve s. av. J.-C."
    static let hebrewBible = "Bible hébraïque : livres mis par écrit entre le VIIIe et le IIe s. av. J.-C. environ, selon les historiens."
    static let deuterocanon = "Livres deutérocanoniques : écrits entre le IIIe et le Ier s. av. J.-C. environ."
    static let gospels = "Évangiles : rédigés entre 65 et 100 apr. J.-C. environ, selon les historiens."
    static let newTestament = "Nouveau Testament : écrit entre 50 et 100 apr. J.-C. environ."
    static let quran = "Coran : révélé à Mahomet entre 610 et 632 apr. J.-C. selon la tradition musulmane ; rassemblé en un recueil vers 650."

    private static let gospelBooks: Set<String> = ["MAT", "MRK", "LUK", "JHN"]
    private static let deuterocanonBooks: Set<String> = [
        "TOB", "JDT", "ESG", "WIS", "SIR", "BAR", "LJE", "DAG", "1MA", "2MA", "PS2", "MAN", "1ES", "2ES",
    ]
    private static let newTestamentBooks: Set<String> = [
        "MAT", "MRK", "LUK", "JHN", "ACT", "ROM", "1CO", "2CO", "GAL", "EPH", "PHP", "COL",
        "1TH", "2TH", "1TI", "2TI", "TIT", "PHM", "HEB", "JAS", "1PE", "2PE", "1JN", "2JN", "3JN", "JUD", "REV",
    ]

    /// Époque de rédaction d'un livre d'un corpus donné.
    static func writing(corpus: Corpus, bookCode: String) -> String {
        switch corpus {
        case .quran: return quran
        case .torah: return torah
        case .bible:
            if Book.torahBooks.contains(bookCode) { return torah }
            if gospelBooks.contains(bookCode) { return gospels }
            if newTestamentBooks.contains(bookCode) { return newTestament }
            if deuterocanonBooks.contains(bookCode) { return deuterocanon }
            return hebrewBible
        }
    }

    /// Époques de rédaction des textes d'un thème, sans doublon, dans l'ordre Bible, Torah, Coran.
    static func writings(for parallel: Parallel, showTorah: Bool = true, showQuran: Bool = true) -> [String] {
        var passages: [(Corpus, String)] = parallel.bible.map { (.bible, $0.bookCode) }
        if showTorah { passages += parallel.torahPassages.map { (.torah, $0.bookCode) } }
        if showQuran { passages += parallel.quran.map { (.quran, $0.bookCode) } }
        return unique(passages.map { writing(corpus: $0.0, bookCode: $0.1) })
    }

    static func unique(_ notes: [String]) -> [String] {
        var seen: Set<String> = []
        return notes.filter { seen.insert($0).inserted }
    }
}
