#!/usr/bin/env python3
"""Checks Ink/Resources/words_<lang>.json. Usage: python3 tools/validate_words.py [en tr az ru es]

Every word must be playable on its own keyboard, appear once, have a definition
and a hint that does not give it away, and every topic and length must be stocked.
"""
import collections
import json
import pathlib
import sys
import unicodedata

ROOT = pathlib.Path(__file__).resolve().parent.parent / "Ink/Resources"
ALPHABETS = {
    "en": "ABCDEFGHIJKLMNOPQRSTUVWXYZ",
    "tr": "ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ",
    "az": "ABCÇDEƏFGĞHXIİJKQLMNOÖPRSŞTUÜVYZ",
    "es": "ABCDEFGHIJKLMNÑOPQRSTUVWXYZ",
    "ru": "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ",
}
TOPICS = ["movies", "science", "geography", "food", "literature", "sports", "music"]
MIN_WORDS = 400
MIN_PER_TOPIC = 45
BANDS = [("3-5", 3, 5, 70), ("6-7", 6, 7, 90), ("8-9", 8, 9, 70), ("10+", 10, 15, 50)]


def lower(text, lang):
    if lang in ("tr", "az"):
        text = text.replace("I", "ı").replace("İ", "i")
    return text.lower()


def plain(ch, alphabet):
    if ch in alphabet:
        return ch
    base = unicodedata.normalize("NFD", ch)[0]
    return base if base in alphabet else None


def check(lang):
    errors = []
    alphabet = ALPHABETS[lang]
    words = json.loads((ROOT / f"words_{lang}.json").read_text())["words"]
    seen = collections.Counter(w["word"] for w in words)
    errors += [f"{w}: appears {n} times" for w, n in seen.items() if n > 1]
    for entry in words:
        word = entry["word"]
        if set(entry) != {"word", "category", "hint", "definition"}:
            errors.append(f"{word}: wrong keys {sorted(entry)}")
            continue
        letters = [c for c in word if c not in " -'’"]
        bad = [c for c in letters if plain(c, alphabet) is None]
        if bad:
            errors.append(f"{word}: not on the keyboard {bad}")
        if not 3 <= len(letters) <= 15:
            errors.append(f"{word}: {len(letters)} letters")
        if entry["category"] not in TOPICS:
            errors.append(f"{word}: topic {entry['category']}")
        needle = lower(word, lang)
        for field, limit in (("hint", 80), ("definition", 180)):
            text = entry[field].strip()
            if not text or len(text) > limit:
                errors.append(f"{word}: {field} has {len(text)} characters (limit {limit})")
            # The definition is shown after the word is over, so only the hint can spoil it.
            if field == "hint" and needle in lower(text, lang).replace(".", " ").replace(",", " ").split():
                errors.append(f"{word}: {field} contains the word")
            if "—" in text:
                errors.append(f"{word}: {field} has an em dash")
    count = lambda w: sum(c.isalpha() for c in w["word"])
    if len(words) < MIN_WORDS:
        errors.append(f"only {len(words)} words, need {MIN_WORDS}")
    topics = collections.Counter(w["category"] for w in words)
    errors += [f"topic {t}: {topics[t]} words, need {MIN_PER_TOPIC}" for t in TOPICS if topics[t] < MIN_PER_TOPIC]
    for name, low, high, need in BANDS:
        have = sum(low <= count(w) <= high for w in words)
        if have < need:
            errors.append(f"length {name}: {have} words, need {need}")
    print(f"{lang}: {len(words)} words, {dict(topics)}, {len(errors)} errors")
    for error in errors:
        print("  ", error)
    return not errors


if __name__ == "__main__":
    results = [check(lang) for lang in (sys.argv[1:] or ALPHABETS)]
    sys.exit(0 if all(results) else 1)
