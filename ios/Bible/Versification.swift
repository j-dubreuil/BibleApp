import Foundation

/// Conversion de la numérotation « standard » (Louis Segond, WEB, parallels.json)
/// vers la numérotation hébraïque (texte massorétique, JPS 1917), pour la Torah.
///
/// Seuls quelques chapitres diffèrent. Exemple : Genèse 31:55 (standard) = Genèse 32:1 (hébreu).
enum Versification {

    private struct Rule {
        let book: String
        let chapter: Int
        let verses: ClosedRange<Int>
        let newChapter: Int
        let offset: Int
    }

    private static let toHebrewRules: [Rule] = [
        Rule(book: "GEN", chapter: 31, verses: 55...55, newChapter: 32, offset: -54),
        Rule(book: "GEN", chapter: 32, verses: 1...32, newChapter: 32, offset: 1),
        Rule(book: "EXO", chapter: 8, verses: 1...4, newChapter: 7, offset: 25),
        Rule(book: "EXO", chapter: 8, verses: 5...32, newChapter: 8, offset: -4),
        Rule(book: "EXO", chapter: 22, verses: 1...1, newChapter: 21, offset: 36),
        Rule(book: "EXO", chapter: 22, verses: 2...31, newChapter: 22, offset: -1),
        Rule(book: "LEV", chapter: 6, verses: 1...7, newChapter: 5, offset: 19),
        Rule(book: "LEV", chapter: 6, verses: 8...30, newChapter: 6, offset: -7),
        Rule(book: "NUM", chapter: 16, verses: 36...50, newChapter: 17, offset: -35),
        Rule(book: "NUM", chapter: 17, verses: 1...13, newChapter: 17, offset: 15),
        Rule(book: "NUM", chapter: 29, verses: 40...40, newChapter: 30, offset: -39),
        Rule(book: "NUM", chapter: 30, verses: 1...16, newChapter: 30, offset: 1),
        Rule(book: "DEU", chapter: 12, verses: 32...32, newChapter: 13, offset: -31),
        Rule(book: "DEU", chapter: 13, verses: 1...18, newChapter: 13, offset: 1),
        Rule(book: "DEU", chapter: 22, verses: 30...30, newChapter: 23, offset: -29),
        Rule(book: "DEU", chapter: 23, verses: 1...25, newChapter: 23, offset: 1),
        Rule(book: "DEU", chapter: 29, verses: 1...1, newChapter: 28, offset: 68),
        Rule(book: "DEU", chapter: 29, verses: 2...29, newChapter: 29, offset: -1),
    ]

    static func toHebrew(book: String, chapter: Int, verse: Int) -> (chapter: Int, verse: Int) {
        for rule in toHebrewRules
        where rule.book == book && rule.chapter == chapter && rule.verses.contains(verse) {
            return (rule.newChapter, verse + rule.offset)
        }
        return (chapter, verse)
    }

    static func toHebrew(_ passage: Passage) -> Passage {
        let start = toHebrew(book: passage.bookCode, chapter: passage.c1, verse: passage.v1)
        let end = toHebrew(book: passage.bookCode, chapter: passage.c2, verse: passage.v2)
        return Passage(bookCode: passage.bookCode, c1: start.chapter, v1: start.verse,
                       c2: end.chapter, v2: end.verse)
    }
}
