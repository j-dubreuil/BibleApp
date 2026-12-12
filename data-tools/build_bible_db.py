#!/usr/bin/env python3
"""
Construit bible.sqlite, la base embarquée dans l'app iOS.

Contenu :
  - Bible   : fichiers VPL d'eBible.org (Louis Segond, WEB, Vulgate)
  - Torah   : fichiers VPL d'eBible.org (hébreu WLC, JPS 1917), limités à Genèse–Deutéronome
  - Coran   : fichiers texte Tanzil au format « sourate|verset|texte »
  - parallels.json : passages parallèles Bible / Torah / Coran
  - names.py       : équivalences de noms propres pour la recherche par mots

Usage :
    python3 build_bible_db.py translations.json bible.sqlite
"""
import json
import re
import sqlite3
import sys
import zipfile
from pathlib import Path

from books import BOOKS, LANGS, SURAS
from names import NAMES, NAME_LANGS

SCHEMA_VERSION = 4

VPL_LINE = re.compile(r"^([0-9A-Z]{3})\s+(\d+):(\d+)(?:-\d+)?\s*(.*)$")
TANZIL_LINE = re.compile(r"^(\d+)\|(\d+)\|(.*)$")
REF = re.compile(r"^(Q|[0-9A-Z]{3})\s+(\d+):(\d+)(?:-(?:(\d+):)?(\d+))?$")

SCHEMA = """
CREATE TABLE translations(
    id TEXT PRIMARY KEY,
    corpus TEXT NOT NULL,          -- bible | torah | quran
    name TEXT NOT NULL, language TEXT NOT NULL,
    direction TEXT NOT NULL,       -- ltr | rtl
    versification TEXT NOT NULL,   -- standard | hebrew
    psalms TEXT NOT NULL,          -- greek (Vulgate, Septante) | hebrew | '' (pas de Psaumes)
    tradition TEXT NOT NULL,       -- d'où vient cette traduction (affiché dans l'app)
    license TEXT NOT NULL, sort INTEGER NOT NULL);
CREATE TABLE books(code TEXT PRIMARY KEY, ord INTEGER NOT NULL, testament TEXT NOT NULL);
CREATE TABLE book_names(code TEXT NOT NULL, lang TEXT NOT NULL, name TEXT NOT NULL,
    PRIMARY KEY(code, lang));
CREATE TABLE sura_names(number INTEGER PRIMARY KEY, name TEXT NOT NULL);
CREATE TABLE translation_books(translation_id TEXT NOT NULL, book_code TEXT NOT NULL,
    chapter_count INTEGER NOT NULL, PRIMARY KEY(translation_id, book_code));
CREATE TABLE verses(
    id INTEGER PRIMARY KEY, translation_id TEXT NOT NULL, book_code TEXT NOT NULL,
    chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
    text TEXT NOT NULL,          -- texte affiché, tel que fourni par la source
    search_text TEXT NOT NULL);  -- texte normalisé pour la recherche
CREATE INDEX idx_verses_loc ON verses(translation_id, book_code, chapter, verse);
CREATE VIRTUAL TABLE verses_fts USING fts5(
    search_text, content='verses', content_rowid='id',
    tokenize='unicode61 remove_diacritics 2');
CREATE TABLE parallels(
    id TEXT PRIMARY KEY, ord INTEGER NOT NULL, kind TEXT NOT NULL,
    theme_fr TEXT NOT NULL, theme_en TEXT NOT NULL,
    note_fr TEXT NOT NULL, note_en TEXT NOT NULL,
    period_fr TEXT NOT NULL, period_en TEXT NOT NULL);  -- époque racontée
CREATE TABLE parallel_refs(
    parallel_id TEXT NOT NULL, corpus TEXT NOT NULL, ord INTEGER NOT NULL,
    book_code TEXT NOT NULL, c1 INTEGER NOT NULL, v1 INTEGER NOT NULL,
    c2 INTEGER NOT NULL, v2 INTEGER NOT NULL);
CREATE INDEX idx_parallel_refs_book ON parallel_refs(corpus, book_code);
CREATE TABLE names(key TEXT NOT NULL, lang TEXT NOT NULL, form TEXT NOT NULL);
"""

# --- Normalisation pour la recherche -------------------------------------------
# Doit rester identique à SearchQuery.normalize (Swift).
# Le texte affiché n'est jamais modifié ; seule la colonne search_text l'est.

ARABIC_LETTERS = {"أ": "ا", "إ": "ا", "آ": "ا", "ٱ": "ا", "ى": "ي", "ة": "ه", "ؤ": "و", "ئ": "ي"}
LIGATURES = {"æ": "ae", "Æ": "Ae", "œ": "oe", "Œ": "Oe"}


def is_vowel_mark(cp: int) -> bool:
    """Voyelles et accents de cantillation hébreux, voyelles (harakat) arabes."""
    return (0x0591 <= cp <= 0x05BD or cp in (0x05BF, 0x05C1, 0x05C2, 0x05C4, 0x05C5, 0x05C7)
            or 0x0610 <= cp <= 0x061A or 0x064B <= cp <= 0x065F or cp == 0x0670
            or 0x06D6 <= cp <= 0x06ED or cp == 0x0640)


def normalize_for_search(text: str) -> str:
    out = []
    for ch in text:
        if is_vowel_mark(ord(ch)):
            continue
        out.append(LIGATURES.get(ch) or ARABIC_LETTERS.get(ch) or ch)
    return "".join(out)


def clean_text(text: str) -> str:
    text = text.replace("¶", " ")
    return re.sub(r"\s+", " ", text).strip()


# --- Lecture des sources --------------------------------------------------------

def read_lines(source: Path, member_suffix: str) -> list[str]:
    if source.suffix.lower() == ".zip":
        with zipfile.ZipFile(source) as z:
            names = [n for n in z.namelist() if n.lower().endswith(member_suffix)] or \
                    [n for n in z.namelist() if n.lower().endswith(".txt")]
            if not names:
                sys.exit(f"Aucun fichier texte trouvé dans {source}")
            data = z.read(names[0])
    else:
        data = source.read_bytes()
    return data.decode("utf-8-sig").splitlines()


def parse(lines: list[str], fmt: str, label: str):
    """Renvoie {(livre, chapitre, verset): texte}."""
    verses: dict[tuple[str, int, int], str] = {}
    skipped = 0
    for line in lines:
        if not line.strip() or line.startswith("#"):
            continue
        if fmt == "tanzil":
            m = TANZIL_LINE.match(line)
            if not m:
                skipped += 1
                continue
            book, ch, vs, text = "QUR", int(m.group(1)), int(m.group(2)), m.group(3).strip()
        else:
            m = VPL_LINE.match(line)
            if not m:
                skipped += 1
                continue
            book, ch, vs, text = m.group(1), int(m.group(2)), int(m.group(3)), clean_text(m.group(4))
        if not text:
            continue
        key = (book, ch, vs)
        verses[key] = f"{verses[key]} {text}" if key in verses else text
    if skipped:
        print(f"  [{label}] {skipped} ligne(s) non reconnue(s) ignorée(s)")
    return verses


def detect_psalms(verses) -> str:
    """Numérotation grecque (Vulgate, Septante) si le Psaume 9 compte plus de 30 versets :
    il réunit alors les Psaumes 9 et 10 de la numérotation hébraïque."""
    ps9 = [v for (b, c, v) in verses if b == "PSA" and c == 9]
    if not ps9:
        return ""
    return "greek" if max(ps9) > 30 else "hebrew"


def detect_versification(verses) -> str:
    """Numérotation hébraïque si Genèse 31 s'arrête au verset 54 (55 en numérotation standard)."""
    gen31 = [v for (b, c, v) in verses if b == "GEN" and c == 31]
    return "hebrew" if gen31 and max(gen31) == 54 else "standard"


# --- Parallèles -----------------------------------------------------------------

def parse_ref(ref: str, known_books: set[str]):
    m = REF.match(ref.strip())
    if not m:
        raise ValueError(f"référence illisible : {ref!r}")
    book, c1, v1 = m.group(1), int(m.group(2)), int(m.group(3))
    c2 = int(m.group(4)) if m.group(4) else c1
    v2 = int(m.group(5)) if m.group(5) else v1
    if book == "Q":
        book = "QUR"
    if book not in known_books:
        raise ValueError(f"livre inconnu dans {ref!r}")
    if (c2, v2) < (c1, v1):
        raise ValueError(f"fin avant le début dans {ref!r}")
    return book, c1, v1, c2, v2


def import_parallels(db, path: Path, known_books: set[str]) -> int:
    data = json.loads(path.read_text(encoding="utf-8"))
    for ord_, p in enumerate(data["parallels"]):
        period = p.get("period", {})
        db.execute("INSERT INTO parallels VALUES (?,?,?,?,?,?,?,?,?)",
                   (p["id"], ord_, p["kind"], p["theme"]["fr"], p["theme"]["en"],
                    p["note"]["fr"], p["note"]["en"], period.get("fr", ""), period.get("en", "")))
        for corpus in ("bible", "torah", "quran"):
            for i, ref in enumerate(p.get(corpus, [])):
                try:
                    book, c1, v1, c2, v2 = parse_ref(ref, known_books)
                except ValueError as e:
                    sys.exit(f"parallels.json, « {p['id']} » : {e}")
                db.execute("INSERT INTO parallel_refs VALUES (?,?,?,?,?,?,?,?)",
                           (p["id"], corpus, i, book, c1, v1, c2, v2))
    return len(data["parallels"])


def check_parallel_refs(db) -> None:
    """Signale les références qui ne pointent vers aucun verset existant."""
    rows = db.execute("""
        SELECT r.parallel_id, r.corpus, r.book_code, r.c1, r.v1, r.c2, r.v2,
               (SELECT t.id FROM translations t WHERE t.corpus = r.corpus ORDER BY t.sort LIMIT 1)
        FROM parallel_refs r""").fetchall()
    for pid, corpus, book, c1, v1, c2, v2, tid in rows:
        if tid is None:
            continue
        for c, v in ((c1, v1), (c2, v2)):
            found = db.execute("SELECT 1 FROM verses WHERE translation_id=? AND book_code=? "
                               "AND chapter=? AND verse=?", (tid, book, c, v)).fetchone()
            if not found:
                print(f"  ! parallèle « {pid} » : {book} {c}:{v} absent de {tid}")


# --- Construction ---------------------------------------------------------------

def build(config_path: Path, out_path: Path) -> None:
    config = json.loads(config_path.read_text(encoding="utf-8"))
    if out_path.exists():
        out_path.unlink()
    db = sqlite3.connect(out_path)
    db.executescript(SCHEMA)

    order = {code: i for i, (code, *_rest) in enumerate(BOOKS)}
    for i, (code, testament, *names) in enumerate(BOOKS):
        db.execute("INSERT INTO books VALUES (?,?,?)", (code, i, testament))
        for lang, name in zip(LANGS, names):
            db.execute("INSERT INTO book_names VALUES (?,?,?)", (code, lang, name))
    db.executemany("INSERT INTO sura_names VALUES (?,?)", list(enumerate(SURAS, start=1)))

    for sort, t in enumerate(config):
        source = (config_path.parent / t["source"]).resolve()
        if not source.exists():
            if t.get("optional"):
                print(f"→ {t['id']} ignorée (fichier absent : {source.name})")
                continue
            sys.exit(f"Fichier introuvable : {source}")
        fmt = t.get("format", "vpl")
        print(f"→ {t['id']} ({t['name']}) depuis {source.name}")
        lines = read_lines(source, ".txt" if fmt == "tanzil" else "_vpl.txt")
        verses = parse(lines, fmt, t["id"])
        if t.get("books"):
            keep = set(t["books"])
            verses = {k: v for k, v in verses.items() if k[0] in keep}

        versification = detect_versification(verses)
        psalms = detect_psalms(verses)
        db.execute("INSERT INTO translations VALUES (?,?,?,?,?,?,?,?,?,?)",
                   (t["id"], t.get("corpus", "bible"), t["name"], t["language"],
                    t.get("direction", "ltr"), versification, psalms, t.get("tradition", ""),
                    t["license"], sort))

        for code in sorted({b for b, _, _ in verses if b not in order}):
            print(f"  ! livre inconnu {code} : ajouté avec son code comme nom")
            order[code] = len(order)
            db.execute("INSERT OR IGNORE INTO books VALUES (?,?,?)", (code, order[code], "AP"))
            for lang in LANGS:
                db.execute("INSERT OR IGNORE INTO book_names VALUES (?,?,?)", (code, lang, code))

        # Ordre canonique : l'ordre des id = l'ordre de lecture.
        rows = sorted(verses.items(), key=lambda kv: (order[kv[0][0]], kv[0][1], kv[0][2]))
        db.executemany(
            "INSERT INTO verses(translation_id, book_code, chapter, verse, text, search_text) "
            "VALUES (?,?,?,?,?,?)",
            [(t["id"], b, c, v, text, normalize_for_search(text)) for (b, c, v), text in rows])
        db.execute("""INSERT INTO translation_books
                      SELECT translation_id, book_code, MAX(chapter) FROM verses
                      WHERE translation_id = ? GROUP BY book_code""", (t["id"],))
        n_books = len({b for b, _, _ in verses})
        extra = " — numérotation hébraïque" if versification == "hebrew" else ""
        if psalms == "greek":
            extra += " — Psaumes en numérotation grecque"
        print(f"  {len(rows)} versets, {n_books} livre(s){extra}")

    db.execute("INSERT INTO verses_fts(rowid, search_text) SELECT id, search_text FROM verses")
    db.execute("INSERT INTO verses_fts(verses_fts) VALUES('optimize')")

    parallels_path = config_path.parent / "parallels.json"
    if parallels_path.exists():
        n = import_parallels(db, parallels_path, set(order))
        print(f"→ {n} thèmes de passages parallèles")
        check_parallel_refs(db)

    for key, forms_by_lang in NAMES.items():
        for lang, forms in zip(NAME_LANGS, forms_by_lang):
            db.executemany("INSERT INTO names VALUES (?,?,?)", [(key, lang, f) for f in forms])
    print(f"→ {len(NAMES)} noms propres")

    db.execute(f"PRAGMA user_version = {SCHEMA_VERSION}")
    db.commit()
    db.execute("VACUUM")
    db.close()
    print(f"✓ {out_path} ({out_path.stat().st_size / 1_048_576:.1f} Mo)")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    build(Path(sys.argv[1]), Path(sys.argv[2]))
