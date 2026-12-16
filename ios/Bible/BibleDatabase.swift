import Foundation
import SQLite3

enum BibleDatabaseError: LocalizedError {
    case notFound
    case openFailed(String)
    case queryFailed(String)
    case outdated

    var errorDescription: String? {
        switch self {
        case .notFound: "Le fichier bible.sqlite est absent du bundle de l'app."
        case .openFailed(let m): "Ouverture de la base impossible : \(m)"
        case .queryFailed(let m): "Erreur SQL : \(m)"
        case .outdated: "bible.sqlite date d'une version précédente : reconstruisez-la avec build_bible_db.py."
        }
    }
}

/// Accès en lecture seule à bible.sqlite (embarqué dans l'app).
/// Utilise directement l'API C de SQLite fournie par iOS : aucune dépendance externe.
final class BibleDatabase {
    static let schemaVersion = 4

    private let db: OpaquePointer
    private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    init(url: URL) throws {
        var handle: OpaquePointer?
        guard sqlite3_open_v2(url.path, &handle, SQLITE_OPEN_READONLY, nil) == SQLITE_OK,
              let handle else {
            let message = handle.map { String(cString: sqlite3_errmsg($0)) } ?? "inconnue"
            sqlite3_close(handle)
            throw BibleDatabaseError.openFailed(message)
        }
        db = handle
        let version = try query("PRAGMA user_version") { s in int(s, 0) }.first ?? 0
        guard version >= Self.schemaVersion else { throw BibleDatabaseError.outdated }
    }

    static func bundled() throws -> BibleDatabase {
        guard let url = Bundle.main.url(forResource: "bible", withExtension: "sqlite") else {
            throw BibleDatabaseError.notFound
        }
        return try BibleDatabase(url: url)
    }

    // MARK: - Traductions et livres

    func translations() throws -> [Translation] {
        let sql = """
            SELECT id, corpus, name, language, direction, versification, psalms, tradition, license
            FROM translations ORDER BY sort
            """
        return try query(sql) { s in
            Translation(id: text(s, 0), corpus: Corpus(rawValue: text(s, 1)) ?? .bible,
                        name: text(s, 2), language: text(s, 3),
                        isRightToLeft: text(s, 4) == "rtl",
                        usesHebrewVersification: text(s, 5) == "hebrew",
                        usesGreekPsalms: text(s, 6) == "greek",
                        tradition: text(s, 7),
                        license: text(s, 8))
        }
    }

    func books(translationID: String) throws -> [Book] {
        let sql = """
            SELECT b.code, COALESCE(n.name, f.name, b.code), b.testament, tb.chapter_count
            FROM translation_books tb
            JOIN books b ON b.code = tb.book_code
            JOIN translations t ON t.id = tb.translation_id
            LEFT JOIN book_names n ON n.code = b.code AND n.lang = t.language
            LEFT JOIN book_names f ON f.code = b.code AND f.lang = 'fr'
            WHERE tb.translation_id = ?
            ORDER BY b.ord
            """
        return try query(sql, bind: [.text(translationID)]) { s in
            Book(code: text(s, 0), name: text(s, 1),
                 testament: Testament(rawValue: text(s, 2)) ?? .appendix,
                 chapterCount: int(s, 3))
        }
    }

    /// Noms des livres dans une langue donnée (sert de secours pour l'affichage des références).
    func bookNames(lang: String) throws -> [String: String] {
        let rows = try query("SELECT code, name FROM book_names WHERE lang = ?", bind: [.text(lang)]) { s in
            (text(s, 0), text(s, 1))
        }
        return Dictionary(rows, uniquingKeysWith: { first, _ in first })
    }

    func suraNames() throws -> [Int: String] {
        let rows = try query("SELECT number, name FROM sura_names") { s in (int(s, 0), text(s, 1)) }
        return Dictionary(rows, uniquingKeysWith: { first, _ in first })
    }

    // MARK: - Versets

    func verses(translationID: String, bookCode: String, chapter: Int) throws -> [Verse] {
        try verses(translationID: translationID,
                   passage: Passage(bookCode: bookCode, c1: chapter, v1: 0, c2: chapter, v2: 999))
    }

    func verses(translationID: String, passage: Passage) throws -> [Verse] {
        let sql = """
            SELECT id, chapter, verse, text FROM verses
            WHERE translation_id = ? AND book_code = ?
              AND chapter * 1000 + verse BETWEEN ? AND ?
            ORDER BY chapter, verse
            """
        let bind: [Value] = [.text(translationID), .text(passage.bookCode),
                             .int(passage.startKey), .int(passage.endKey)]
        return try query(sql, bind: bind) { s in
            Verse(id: sqlite3_column_int64(s, 0), chapter: int(s, 1), number: int(s, 2), text: text(s, 3))
        }
    }

    // MARK: - Recherche

    /// `ftsQuery` doit venir de `SearchQuery`.
    func search(translationID: String, ftsQuery: String, limit: Int) throws -> [SearchHit] {
        let sql = """
            SELECT v.id, v.book_code, COALESCE(n.name, f.name, v.book_code), v.chapter, v.verse, v.text
            FROM verses_fts
            CROSS JOIN verses v ON v.id = verses_fts.rowid
            JOIN translations t ON t.id = v.translation_id
            LEFT JOIN book_names n ON n.code = v.book_code AND n.lang = t.language
            LEFT JOIN book_names f ON f.code = v.book_code AND f.lang = 'fr'
            WHERE verses_fts MATCH ? AND v.translation_id = ?
            ORDER BY verses_fts.rowid
            LIMIT ?
            """
        return try query(sql, bind: [.text(ftsQuery), .text(translationID), .int(limit)]) { s in
            SearchHit(id: sqlite3_column_int64(s, 0), bookCode: text(s, 1), bookName: text(s, 2),
                      chapter: int(s, 3), verse: int(s, 4), text: text(s, 5))
        }
    }

    func searchCount(translationID: String, ftsQuery: String) throws -> Int {
        let sql = """
            SELECT count(*) FROM verses_fts
            CROSS JOIN verses v ON v.id = verses_fts.rowid
            WHERE verses_fts MATCH ? AND v.translation_id = ?
            """
        return try query(sql, bind: [.text(ftsQuery), .text(translationID)]) { s in int(s, 0) }.first ?? 0
    }

    // MARK: - Parallèles et noms propres

    func parallels() throws -> [Parallel] {
        var list = try query("SELECT id, kind, theme_fr, note_fr, period_fr FROM parallels ORDER BY ord") { s in
            Parallel(id: text(s, 0), kind: ParallelKind(rawValue: text(s, 1)) ?? .parallel,
                     theme: text(s, 2), note: text(s, 3), period: text(s, 4))
        }
        let refs = try query("""
            SELECT parallel_id, corpus, book_code, c1, v1, c2, v2
            FROM parallel_refs ORDER BY parallel_id, corpus, ord
            """) { s in
            (text(s, 0), text(s, 1),
             Passage(bookCode: text(s, 2), c1: int(s, 3), v1: int(s, 4), c2: int(s, 5), v2: int(s, 6)))
        }
        let index = Dictionary(uniqueKeysWithValues: list.enumerated().map { ($1.id, $0) })
        for (parallelID, corpus, passage) in refs {
            guard let i = index[parallelID] else { continue }
            switch Corpus(rawValue: corpus) {
            case .bible: list[i].bible.append(passage)
            case .torah: list[i].torah.append(passage)
            case .quran: list[i].quran.append(passage)
            case nil: break
            }
        }
        return list
    }

    /// [clé : [langue : [formes]]], ex. ["moses": ["fr": ["Moïse"], "qen": ["Moses"], …]]
    func names() throws -> [String: [String: [String]]] {
        let rows = try query("SELECT key, lang, form FROM names") { s in (text(s, 0), text(s, 1), text(s, 2)) }
        var result: [String: [String: [String]]] = [:]
        for (key, lang, form) in rows {
            result[key, default: [:]][lang, default: []].append(form)
        }
        return result
    }

    // MARK: - Utilitaires SQLite

    private enum Value {
        case text(String), int(Int)
    }

    private func query<T>(_ sql: String, bind values: [Value] = [],
                          row: (OpaquePointer) -> T) throws -> [T] {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK,
              let statement else {
            throw BibleDatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(statement) }

        for (index, value) in values.enumerated() {
            let position = Int32(index + 1)
            switch value {
            case .text(let s): sqlite3_bind_text(statement, position, s, -1, Self.transient)
            case .int(let i): sqlite3_bind_int64(statement, position, Int64(i))
            }
        }

        var results: [T] = []
        while true {
            let status = sqlite3_step(statement)
            if status == SQLITE_ROW {
                results.append(row(statement))
            } else if status == SQLITE_DONE {
                break
            } else {
                throw BibleDatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
            }
        }
        return results
    }
}

private func text(_ statement: OpaquePointer, _ column: Int32) -> String {
    sqlite3_column_text(statement, column).map { String(cString: $0) } ?? ""
}

private func int(_ statement: OpaquePointer, _ column: Int32) -> Int {
    Int(sqlite3_column_int64(statement, column))
}
