import Foundation

/// Contenu de la page d'accueil (identique à la version web).
extension BibleStore {
    struct DailyVerse {
        let bookCode: String
        let chapter: Int
        let verse: Int
        let text: String
        let reference: String
    }

    /// Versets du jour : passages connus, d'un seul verset, numérotés de la même façon dans les trois
    /// traductions (Psaumes en numérotation hébraïque, convertie pour la Vulgate).
    static let versesOfTheDay: [(String, Int, Int)] = [
        ("GEN", 1, 1), ("JHN", 1, 1), ("PSA", 23, 1), ("MAT", 5, 9), ("ISA", 41, 10), ("1CO", 13, 4),
        ("MIC", 6, 8), ("JHN", 13, 34), ("PRO", 3, 5), ("ROM", 12, 21), ("GEN", 1, 27), ("MAT", 11, 28),
        ("PSA", 119, 105), ("1JN", 4, 8), ("DEU", 6, 4), ("LUK", 6, 31), ("ECC", 3, 1), ("JHN", 8, 32),
        ("JOS", 1, 9), ("PHP", 4, 13), ("LEV", 19, 18), ("MAT", 7, 7), ("PSA", 121, 1), ("GAL", 5, 22),
        ("1SA", 16, 7), ("JHN", 14, 6), ("ISA", 40, 31), ("EPH", 4, 32), ("EXO", 3, 14), ("LUK", 6, 36),
        ("PSA", 27, 1), ("ROM", 8, 28), ("JER", 29, 11), ("MAT", 6, 34), ("PRO", 17, 17), ("1CO", 13, 13),
        ("LAM", 3, 22), ("JHN", 15, 13), ("HEB", 11, 1), ("GEN", 12, 2), ("MAT", 5, 14), ("COL", 3, 14),
        ("PSA", 136, 1), ("ACT", 20, 35), ("JAS", 1, 19), ("EXO", 20, 12), ("1PE", 5, 7), ("1JN", 4, 18),
        ("DEU", 31, 6), ("MAT", 22, 39), ("1TH", 5, 16), ("JHN", 3, 16), ("REV", 21, 4),
    ]

    /// Jour local : le verset change à minuit et c'est le même pour tous ce jour-là.
    static func dayNumber(_ date: Date = .now) -> Int {
        let offset = TimeZone.current.secondsFromGMT(for: date)
        return Int(floor((date.timeIntervalSince1970 + Double(offset)) / 86_400))
    }

    func verseOfDay(_ date: Date = .now) -> DailyVerse? {
        guard let translation = currentTranslation else { return nil }
        let list = Self.versesOfTheDay
        let start = Self.dayNumber(date) % list.count
        for k in 0..<list.count {
            let (book, c, v) = list[(start + k) % list.count]
            let chapter = book == "PSA" && translation.usesGreekPsalms ? Self.greekPsalm(c) : c
            if let found = verse(chapter, v, book: book, in: translation) {
                return DailyVerse(bookCode: book, chapter: chapter, verse: v, text: found.text,
                                  reference: "\(bookName(book)) \(chapter):\(v)")
            }
        }
        return nil
    }

    func parallelOfDay(_ date: Date = .now) -> Parallel? {
        guard !parallels.isEmpty else { return nil }
        return parallels[(Self.dayNumber(date) * 7 + 3) % parallels.count]
    }

    /// Abréviation de la langue d'une traduction (FR, ENG, LAT), affichée dans le sélecteur.
    /// Si deux traductions bibliques ont la même langue, on ajoute leur sigle pour les distinguer.
    func languageBadge(_ translation: Translation) -> String {
        let badges = ["fr": "FR", "en": "ENG", "la": "LAT", "he": "HÉB", "ar": "AR"]
        let code = badges[translation.language] ?? translation.language.uppercased()
        let same = bibleTranslations.filter { $0.language == translation.language }.count > 1
        return same ? "\(code) \(translation.id)" : code
    }

    func positionTitle(_ position: Position) -> String {
        "\(bookName(position.bookCode)) \(position.chapter)"
    }

    /// Psaume en numérotation hébraïque → numéro grec et latin (pour les psaumes de la liste).
    private static func greekPsalm(_ n: Int) -> Int {
        (11...113).contains(n) || (117...146).contains(n) ? n - 1 : n
    }
}
