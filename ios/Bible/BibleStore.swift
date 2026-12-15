import Foundation
import Observation

/// État de l'app : traduction choisie, position de lecture, chapitre affiché,
/// sélection de versets, et données de comparaison (Torah, Coran, parallèles).
@MainActor
@Observable
final class BibleStore {
    private(set) var translations: [Translation] = []
    private(set) var books: [Book] = []
    private(set) var verses: [Verse] = []
    private(set) var translationID: String = ""
    private(set) var position = Position(bookCode: "GEN", chapter: 1)
    private(set) var loadError: String?
    private(set) var parallels: [Parallel] = []

    var selectedTab: AppTab = .home
    /// Recherche lancée depuis l'accueil, reprise par l'onglet Rechercher.
    var pendingSearch: String?
    var highlightedVerse: Int?
    var scrollRequest: ScrollRequest?
    /// Versets sélectionnés dans le chapitre affiché (numéros).
    var selectedVerses: Set<Int> = []

    private let database: BibleDatabase?
    private let defaults = UserDefaults.standard
    private var frenchBookNames: [String: String] = [:]
    private var suraNames: [Int: String] = [:]
    private var names: [String: [String: [String]]] = [:]

    init() {
        // Toutes les propriétés stockées doivent être initialisées avant
        // d'utiliser les propriétés observées : on passe par des variables locales.
        var opened: BibleDatabase?
        var loaded: [Translation] = []
        var failure: String?
        do {
            let db = try BibleDatabase.bundled()
            loaded = try db.translations()
            opened = db
        } catch {
            failure = error.localizedDescription
        }
        database = opened
        translations = loaded
        loadError = failure
        guard let db = opened else { return }

        parallels = (try? db.parallels()) ?? []
        frenchBookNames = (try? db.bookNames(lang: "fr")) ?? [:]
        suraNames = (try? db.suraNames()) ?? [:]
        names = (try? db.names()) ?? [:]

        let bibles = bibleTranslations
        let savedID = defaults.string(forKey: "translationID")
        translationID = bibles.first { $0.id == savedID }?.id ?? bibles.first?.id ?? ""
        if let data = defaults.data(forKey: "position"),
           let saved = try? JSONDecoder().decode(Position.self, from: data) {
            position = saved
        }
        reloadBooks()
        loadChapter()
    }

    // MARK: - Lecture

    var bibleTranslations: [Translation] { translations.filter { $0.corpus == .bible } }
    func translations(of corpus: Corpus) -> [Translation] { translations.filter { $0.corpus == corpus } }

    var currentTranslation: Translation? { translations.first { $0.id == translationID } }
    var currentBook: Book? { book(code: position.bookCode) }
    func book(code: String) -> Book? { books.first { $0.code == code } }

    var title: String {
        guard let book = currentBook else { return "" }
        return "\(book.name) \(position.chapter)"
    }

    func selectTranslation(_ id: String) {
        guard id != translationID else { return }
        translationID = id
        defaults.set(id, forKey: "translationID")
        reloadBooks()
        loadChapter()
    }

    func go(to bookCode: String, chapter: Int, verse: Int? = nil) {
        position = Position(bookCode: bookCode, chapter: chapter)
        highlightedVerse = verse
        loadChapter()
        scrollRequest = ScrollRequest(verse: verse ?? verses.first?.number ?? 1)
        savePosition()
    }

    var hasPreviousChapter: Bool { previousPosition != nil }
    var hasNextChapter: Bool { nextPosition != nil }

    func goToPreviousChapter() {
        if let p = previousPosition { go(to: p.bookCode, chapter: p.chapter) }
    }

    func goToNextChapter() {
        if let p = nextPosition { go(to: p.bookCode, chapter: p.chapter) }
    }

    /// Note sur la numérotation des Psaumes, affichée sous le titre (ex. Ps 22 latin = Ps 23 hébreu).
    var psalmNumberingNote: String? {
        guard position.bookCode == "PSA", let translation = currentTranslation else { return nil }
        let number = position.chapter
        if translation.usesGreekPsalms {
            guard let other = PsalmNumbering.hebrew(fromGreek: number) else { return nil }
            return "Numérotation grecque et latine. " + other.sentence(for: "dans les Bibles hébraïques et protestantes")
        }
        guard let other = PsalmNumbering.greek(fromHebrew: number) else { return nil }
        return other.sentence(for: "dans la Vulgate et la liturgie orthodoxe")
    }

    // MARK: - Sélection

    func toggleSelection(_ verse: Int) {
        if selectedVerses.contains(verse) {
            selectedVerses.remove(verse)
        } else {
            selectedVerses.insert(verse)
        }
    }

    /// La sélection, étendue du premier au dernier verset choisi.
    var selection: Passage? {
        guard let first = selectedVerses.min(), let last = selectedVerses.max() else { return nil }
        return Passage(bookCode: position.bookCode, chapter: position.chapter, verses: first...last)
    }

    var selectionText: String {
        guard let selection else { return "" }
        return verses
            .filter { $0.number >= selection.v1 && $0.number <= selection.v2 }
            .map(\.text)
            .joined(separator: " ")
    }

    func compareRequestForSelection() -> CompareRequest? {
        guard let selection else { return nil }
        return CompareRequest(passage: selection, text: selectionText)
    }

    // MARK: - Références et textes

    func bookName(_ code: String) -> String {
        book(code: code)?.name ?? frenchBookNames[code] ?? code
    }

    /// « Genèse 6:5-9:17 », « Coran 12:4-22 (Yusuf) »
    func reference(_ passage: Passage, corpus: Corpus) -> String {
        if corpus == .quran {
            let sura = suraNames[passage.c1].map { " (\($0))" } ?? ""
            return "Coran \(passage.numbers)\(sura)"
        }
        return "\(bookName(passage.bookCode)) \(passage.numbers)"
    }

    /// Versets d'un passage dans une traduction donnée, avec conversion
    /// vers la numérotation hébraïque si cette traduction l'utilise.
    func text(of passage: Passage, in translation: Translation) -> [Verse] {
        var target = passage
        if translation.usesHebrewVersification && !(currentTranslation?.usesHebrewVersification ?? false) {
            target = Versification.toHebrew(passage)
        }
        return (try? database?.verses(translationID: translation.id, passage: target)) ?? []
    }

    /// Un seul verset (ex. le texte arabe correspondant à un résultat en anglais).
    func verse(_ chapter: Int, _ verse: Int, book: String, in translation: Translation) -> Verse? {
        let passage = Passage(bookCode: book, c1: chapter, v1: verse, c2: chapter, v2: verse)
        return (try? database?.verses(translationID: translation.id, passage: passage))?.first
    }

    // MARK: - Parallèles

    func parallels(matching passage: Passage) -> [Parallel] {
        parallels.filter { $0.matches(passage) }
    }

    var parallelsInCurrentChapter: [Parallel] {
        parallels.filter { p in
            p.bible.contains { $0.bookCode == position.bookCode && $0.touches(chapter: position.chapter) }
        }
    }

    // MARK: - Noms propres

    /// Clés des noms propres présents dans un texte, dans l'ordre d'apparition.
    /// Les formes sont des débuts de mots ; la comparaison ignore les accents
    /// mais respecte la majuscule initiale (« Lot » ≠ « un lot »).
    func detectNames(in text: String) -> [String] {
        let lang = currentTranslation?.language ?? "fr"
        let words = SearchQuery.normalize(text)
            .components(separatedBy: CharacterSet.letters.inverted)
            .filter { ($0.first?.isUppercase ?? false) }
            .map { $0.folding(options: .diacriticInsensitive, locale: nil) }

        var found: [String] = []
        for word in words {
            for (key, forms) in names where !found.contains(key) {
                let candidates = (forms[lang] ?? []).map {
                    SearchQuery.normalize($0).folding(options: .diacriticInsensitive, locale: nil)
                }
                if candidates.contains(where: { word.hasPrefix($0) }) {
                    found.append(key)
                }
            }
        }
        return found
    }

    /// Libellé français d'un nom propre (pour l'affichage).
    func nameLabel(_ key: String) -> String {
        names[key]?["fr"]?.first ?? key
    }

    /// Formes d'un nom à chercher dans une traduction donnée.
    func nameForms(_ key: String, for translation: Translation) -> [String] {
        let lang = translation.corpus == .quran ? "q" + translation.language : translation.language
        return names[key]?[lang] ?? []
    }

    // MARK: - Recherche

    func search(_ input: String, limit: Int = 300) -> (hits: [SearchHit], total: Int) {
        guard let fts = SearchQuery.fts(from: input) else { return ([], 0) }
        return search(fts: fts, in: translationID, limit: limit)
    }

    func search(fts: String, in translationID: String, limit: Int) -> (hits: [SearchHit], total: Int) {
        guard let database else { return ([], 0) }
        do {
            let hits = try database.search(translationID: translationID, ftsQuery: fts, limit: limit)
            let total = try database.searchCount(translationID: translationID, ftsQuery: fts)
            return (hits, total)
        } catch {
            return ([], 0)
        }
    }

    // MARK: - Interne

    var previousPosition: Position? {
        if position.chapter > 1 {
            return Position(bookCode: position.bookCode, chapter: position.chapter - 1)
        }
        guard let index = books.firstIndex(where: { $0.code == position.bookCode }), index > 0 else { return nil }
        let previous = books[index - 1]
        return Position(bookCode: previous.code, chapter: previous.chapterCount)
    }

    var nextPosition: Position? {
        guard let index = books.firstIndex(where: { $0.code == position.bookCode }) else { return nil }
        if position.chapter < books[index].chapterCount {
            return Position(bookCode: position.bookCode, chapter: position.chapter + 1)
        }
        guard index + 1 < books.count else { return nil }
        return Position(bookCode: books[index + 1].code, chapter: 1)
    }

    private func reloadBooks() {
        books = (try? database?.books(translationID: translationID)) ?? []
        // Si le livre n'existe pas dans cette traduction (ex. Tobie absent de la
        // Louis Segond), on revient au début de la Bible.
        if let book = currentBook {
            position.chapter = min(max(position.chapter, 1), book.chapterCount)
        } else if let first = books.first {
            position = Position(bookCode: first.code, chapter: 1)
        }
    }

    private func loadChapter() {
        selectedVerses = []
        verses = (try? database?.verses(translationID: translationID,
                                         bookCode: position.bookCode,
                                         chapter: position.chapter)) ?? []
    }

    private func savePosition() {
        if let data = try? JSONEncoder().encode(position) {
            defaults.set(data, forKey: "position")
        }
    }
}
