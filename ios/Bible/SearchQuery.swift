import SwiftUI

/// Transforme la saisie de l'utilisateur en requête FTS5 sûre.
///
/// - `amour dieu`      → versets contenant les deux mots (et leurs débuts : « amour* »)
/// - `"dieu a tant"`   → expression exacte
/// Les accents, la casse, les ligatures (æ, œ) et les voyelles hébraïques et arabes
/// sont ignorés : « eternel » trouve « Éternel », « بسم » trouve « بِسْمِ ».
enum SearchQuery {

    private static let ligatures: [Character: String] = ["æ": "ae", "Æ": "Ae", "œ": "oe", "Œ": "Oe"]
    private static let arabicLetters: [Character: String] = [
        "أ": "ا", "إ": "ا", "آ": "ا", "ٱ": "ا", "ى": "ي", "ة": "ه", "ؤ": "و", "ئ": "ي",
    ]

    /// Voyelles et accents de cantillation hébreux, voyelles (harakat) arabes.
    private static func isVowelMark(_ v: UInt32) -> Bool {
        (0x0591...0x05BD).contains(v) || [0x05BF, 0x05C1, 0x05C2, 0x05C4, 0x05C5, 0x05C7].contains(v)
            || (0x0610...0x061A).contains(v) || (0x064B...0x065F).contains(v) || v == 0x0670
            || (0x06D6...0x06ED).contains(v) || v == 0x0640
    }

    /// Même normalisation que `normalize_for_search` dans build_bible_db.py.
    static func normalize(_ text: String) -> String {
        var scalars = String.UnicodeScalarView()
        for scalar in text.unicodeScalars where !isVowelMark(scalar.value) {
            scalars.append(scalar)
        }
        var result = ""
        for character in String(scalars) {
            result += ligatures[character] ?? arabicLetters[character] ?? String(character)
        }
        return result
    }

    /// Mots significatifs de la saisie (sert aussi au surlignage des résultats).
    static func terms(from input: String) -> [String] {
        normalize(input)
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
    }

    static func fts(from input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = terms(from: trimmed)
        guard !words.isEmpty else { return nil }

        let isPhrase = trimmed.count > 2 && trimmed.hasPrefix("\"") && trimmed.hasSuffix("\"")
        if isPhrase {
            return "\"" + words.joined(separator: " ") + "\""
        }
        // Chaque mot est mis entre guillemets (neutralise la syntaxe FTS5) et
        // suivi de * pour trouver aussi les mots qui commencent ainsi.
        return words.map { "\"\($0)\"*" }.joined(separator: " ")
    }

    /// Requête « l'un OU l'autre » : sert à chercher des noms propres.
    static func anyOf(_ words: [String]) -> String? {
        let allTerms = words.flatMap { Self.terms(from: $0) }
        guard !allTerms.isEmpty else { return nil }
        return allTerms.map { "\"\($0)\"*" }.joined(separator: " OR ")
    }

    /// Texte avec les mots recherchés en gras et surlignés.
    static func highlighted(_ text: String, terms: [String]) -> AttributedString {
        var attributed = AttributedString(text)
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        for term in terms {
            var searchRange = text.startIndex..<text.endIndex
            while let found = text.range(of: term, options: options, range: searchRange) {
                if let range = Range(found, in: attributed) {
                    attributed[range].inlinePresentationIntent = .stronglyEmphasized
                    attributed[range].backgroundColor = .yellow.opacity(0.35)
                }
                searchRange = found.upperBound..<text.endIndex
            }
        }
        return attributed
    }
}
