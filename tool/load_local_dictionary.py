"""Exports built-in local İsim Şehir dictionary entries for a language as JSON.

Reads both:
1. assets/game_data.sql (all 6 categories; categories 2 and 6 match across any lang)
2. database_release/v8.8.0/<lang>/isim_sehir.db.gz (categories 1, 3, 4, 5)
"""

import gzip
import json
import os
import re
import sqlite3
import sys
import tempfile
import unicodedata

CATEGORY_MAP = {
    'isim': 1,
    'name': 1,
    'sehir': 2,
    'city': 2,
    'hayvan': 3,
    'animal': 3,
    'bitki': 4,
    'plant': 4,
    'esya': 5,
    'object': 5,
    'item': 5,
    'ulke': 6,
    'country': 6,
}

SQL_LANG_MAP = {
    'tr': 'turkish',
    'en': 'english',
    'de': 'german',
    'es': 'spanish',
}

SPACES_RE = re.compile(r'\s+')


def normalize(word: str, lang: str) -> str:
    s = unicodedata.normalize('NFC', word).strip().replace('’', "'")
    s = SPACES_RE.sub(' ', s)
    if lang == 'tr':
        s = s.replace('I', 'ı').replace('İ', 'i')
    return s.lower()


def load_game_data_sql(root: str, lang: str, exact: set, compact: set) -> None:
    sql_path = os.path.join(root, 'assets', 'game_data.sql')
    if not os.path.exists(sql_path):
        return

    conn = sqlite3.connect(':memory:')
    try:
        conn.execute(
            'CREATE TABLE words ('
            'id INTEGER PRIMARY KEY AUTOINCREMENT, '
            'category_id INTEGER, '
            'first_letter TEXT, '
            'word_value TEXT, '
            "lang TEXT DEFAULT 'tr')"
        )
        sql_text = open(sql_path, 'r', encoding='utf-8', errors='ignore').read()
        for line in sql_text.splitlines():
            stmt = line.strip()
            if not stmt or stmt.startswith('--'):
                continue
            try:
                conn.execute(stmt)
            except sqlite3.Error:
                continue

        rows = conn.execute(
            'SELECT category_id, word_value, COALESCE(lang, \'tr\') FROM words'
        ).fetchall()
        for cat_id, raw_word, row_lang in rows:
            if cat_id is None or not raw_word:
                continue
            cat_num = int(cat_id)
            if cat_num < 1 or cat_num > 6:
                continue
            if cat_num not in (2, 6) and str(row_lang).strip().lower() != lang:
                continue
            key = normalize(str(raw_word), lang)
            if len(key) < 2:
                continue
            exact.add(f'{cat_num}:{key}')
            compact.add(f"{cat_num}:{key.replace(' ', '')}")
    finally:
        conn.close()


def load_package_db(root: str, lang: str, exact: set, compact: set) -> None:
    gz_path = os.path.join(
        root, 'database_release', 'v8.8.0', lang, 'isim_sehir.db.gz'
    )
    if not os.path.exists(gz_path):
        return

    fd, tmp_path = tempfile.mkstemp(suffix='.db')
    os.close(fd)
    try:
        with gzip.open(gz_path, 'rb') as fin, open(tmp_path, 'wb') as fout:
            fout.write(fin.read())

        conn = sqlite3.connect(tmp_path)
        try:
            cur = conn.cursor()
            sql_lang = SQL_LANG_MAP.get(lang, lang)
            for table, col in [
                ('player_answers', 'normalized_name'),
                ('answer_aliases', 'normalized_alias'),
            ]:
                try:
                    rows = cur.execute(
                        f'SELECT category, {col} FROM {table} WHERE language = ?',
                        (sql_lang,),
                    ).fetchall()
                except sqlite3.Error:
                    continue
                for raw_cat, raw_word in rows:
                    cat_id = CATEGORY_MAP.get(str(raw_cat).strip().lower())
                    if cat_id not in (1, 3, 4, 5) or not raw_word:
                        continue
                    key = normalize(str(raw_word), lang)
                    if len(key) < 2:
                        continue
                    exact.add(f'{cat_id}:{key}')
                    compact.add(f"{cat_id}:{key.replace(' ', '')}")
        finally:
            conn.close()
    finally:
        if os.path.exists(tmp_path):
            os.remove(tmp_path)


def main() -> None:
    if len(sys.argv) < 2:
        print('{"error":"missing language"}')
        sys.exit(1)
    lang = sys.argv[1].strip().lower()
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
    exact = set()
    compact = set()
    load_game_data_sql(root, lang, exact, compact)
    load_package_db(root, lang, exact, compact)
    sys.stdout.write(
        json.dumps(
            {
                'language': lang,
                'exact': sorted(exact),
                'compact': sorted(compact),
            },
            ensure_ascii=False,
        )
    )


if __name__ == '__main__':
    main()
