#!/usr/bin/env python3
"""Checks the translations and writes what the app needs from them.

usage: languages.py [--write]
  languages/app.txt          every text in the app
  languages/meanings/*.txt   word|Spanish (Mexico)|Portuguese (Brazil)|Japanese, without the full stop
Meanings are checked for the topics waiting in next/ too.
With --write it makes languages/built/: Localizable.xcstrings, meanings-<language>.json and sounds.json, for the words in the app.
"""
import json, re, sys, unicodedata
from pathlib import Path

from swift_texts import texts

ROOT = Path(__file__).resolve().parent.parent
LANGUAGES = ["es-MX", "pt-BR", "ja"]
# The ones that go live first. Japanese is written too, and joins by adding it here.
READY = ["es-MX", "pt-BR"]
LONGEST = {"es-MX": 50, "pt-BR": 50, "ja": 23}
# In the code but not for translating: sample words, a file ending, picture names and the test flag "night".
NOT_TEXT = {"nascent", "incisive", "languid", "halcyon", "candid", "luminous", "susurrus", "txt", "chevron.right", "heart", "heart.fill", "square.and.arrow.up", "\n", " AM", " PM", "u{A0}AM", "u{A0}PM", "Duskword.csv", "night"}
ALLOWED_SAME = {"OK", "Plus", "Widgets", "Debate", "Romance"}
HOLE = re.compile(r"%(?:(\d)\$)?(@|lld)")


def holes(text):
    """The filled-in parts in the order the app hands them over."""
    found = [(int(n) if n else i, kind) for i, (n, kind) in enumerate(HOLE.findall(text), 1)]
    return [kind for _, kind in sorted(found)]


def app_texts(problems):
    body = "".join(l for l in (ROOT / "languages/app.txt").read_text(encoding="utf-8").splitlines(True) if not l.startswith("#"))
    out = {}
    for block in body.strip().split("\n\n"):
        lines = [l.replace("\\n", "\n") for l in block.strip().split("\n")]
        if len(lines) != 4:
            problems.append(f"app.txt: {lines[0]!r} has {len(lines) - 1} translations")
            continue
        if lines[0] in out:
            problems.append(f"app.txt: {lines[0]!r} is there twice")
        out[lines[0]] = dict(zip(LANGUAGES, lines[1:]))
        for language, text in out[lines[0]].items():
            if holes(text) != holes(lines[0]):
                problems.append(f"{language}: {lines[0]!r} has other filled-in parts")
            if text == lines[0] and text not in ALLOWED_SAME:
                problems.append(f"{language}: {lines[0]!r} is still in English")
            if language != "ja" and text.count("\n") != lines[0].count("\n"):
                problems.append(f"{language}: {lines[0]!r} has other line breaks")
    needed = set(texts()) - NOT_TEXT
    problems += [f"app.txt: missing {k!r}" for k in sorted(needed - set(out))]
    problems += [f"app.txt: no longer in the app: {k!r}" for k in sorted(set(out) - needed)]
    return out


def words_in(file):
    return {d["w"] for l in json.loads((ROOT / file).read_text(encoding="utf-8")).values() for d in l}


def meanings(problems):
    words = words_in("Resources/words.json") | words_in("next/words.json")
    out = {language: {} for language in LANGUAGES}
    for file in sorted((ROOT / "languages/meanings").glob("*.txt")):
        for line in file.read_text(encoding="utf-8").splitlines():
            word, *translations = line.split("|")
            if word not in words or len(translations) != 3 or word in out["ja"]:
                problems.append(f"{file.name}: unknown, repeated or incomplete: {line}")
                continue
            for language, text in zip(LANGUAGES, translations):
                if not text or text != text.strip() or text[-1] in ".。":
                    problems.append(f"{language} {word}: empty, or has spaces or a full stop at the end")
                if len(text) > LONGEST[language]:
                    problems.append(f"{language} {word}: {len(text)} long: {text}")
                japanese = any(unicodedata.name(c, "").startswith(("HIRAGANA", "KATAKANA", "CJK")) for c in text)
                if japanese != (language == "ja"):
                    problems.append(f"{language} {word}: wrong alphabet: {text}")
                out[language][word] = text if language == "ja" else text[0].upper() + text[1:] + "."
    problems += [f"no meaning for {w}" for w in words if w not in out["ja"]]
    return out


def main():
    problems = []
    app, words = app_texts(problems), meanings(problems)
    print("\n".join(problems))
    print(len(app), "app texts and", len(words["ja"]), "meanings in", len(LANGUAGES), "languages,", len(problems), "problems")
    if problems:
        sys.exit(1)
    if "--write" in sys.argv:
        built = ROOT / "languages/built"
        built.mkdir(exist_ok=True)
        strings = {k: {"extractionState": "manual", "localizations": {l: {"stringUnit": {"state": "translated", "value": v}} for l, v in t.items() if l in READY}}
                   for k, t in app.items()}
        catalog = {"sourceLanguage": "en", "strings": dict(sorted(strings.items())), "version": "1.0"}
        (built / "Localizable.xcstrings").write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        now = words_in("Resources/words.json")
        sounds = json.loads((ROOT / "languages/sounds.json").read_text(encoding="utf-8"))
        for name, all_ in [("sounds", sounds)] + [(f"meanings-{l}", words[l]) for l in READY]:
            (built / f"{name}.json").write_text(json.dumps({w: t for w, t in all_.items() if w in now}, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")


if __name__ == "__main__":
    main()
