#!/usr/bin/env python3
"""Checks the translations and writes what the app needs from them.

usage: languages.py [--write]
  languages/app.txt          every text in the app
  languages/meanings/*.txt   word|Spanish (Mexico)|Portuguese (Brazil)|Japanese|Arabic, without the full stop
Meanings are checked for the topics waiting in next/ too.
With --write it makes languages/built/: Localizable.xcstrings, meanings-<language>.json and sounds.json, for the words in the app.
"""
import json, re, sys, unicodedata
from pathlib import Path

from swift_texts import texts

ROOT = Path(__file__).resolve().parent.parent
LANGUAGES = ["es-MX", "pt-BR", "ja", "ar"]
# The ones that go live first. Japanese is written too, and joins by adding it here.
READY = ["es-MX", "pt-BR", "ar"]
LONGEST = {"es-MX": 50, "pt-BR": 50, "ja": 23, "ar": 46}
# In the code but not for translating: sample words, a file ending, picture names and the test flag "night".
NOT_TEXT = {"nascent", "incisive", "languid", "halcyon", "candid", "luminous", "susurrus", "txt", "chevron.forward", "heart", "heart.fill", "square.and.arrow.up", "\n", " AM", " PM", "u{A0}AM", "u{A0}PM", "Duskword.csv", "night", "LicensesArabic"}
ALLOWED_SAME = {"OK", "Plus", "Widgets", "Debate", "Romance"}
HOLE = re.compile(r"%(?:(\d)\$)?(@|lld)")
# Arabic counts in six ways: 0, 1, 2, 3 to 10, 11 to 99, and the rest.
FORMS = ["zero", "one", "two", "few", "many", "other"]
SPELLED_OUT = {"zero", "one", "two"} # these say the number in words
# Names that stay in Latin letters in an Arabic text.
LATIN = re.compile(r"%(?:\d\$)?(?:@|lld)|[A-Za-z][A-Za-z ]*[A-Za-z](?: \(CC BY 4\.0\))?")


def holes(text):
    """The filled-in parts in the order the app hands them over."""
    found = [(int(n) if n else i, kind) for i, (n, kind) in enumerate(HOLE.findall(text), 1)]
    return [kind for _, kind in sorted(found)]


def forms(text):
    """Arabic: "one: … | two: … | …" as {"one": "…", "two": "…"}. None for a text that counts nothing."""
    return dict(part.split(": ", 1) for part in text.split(" | ")) if text.startswith("zero: ") else None


def apart(text):
    """Invisible marks around what is not Arabic, so that the full stops and commas next to it stay in their place."""
    return LATIN.sub(lambda m: m[0] if m[0] == text or m[0].endswith("lld") else f"\u2068{m[0]}\u2069", text)


def is_arabic(text):
    return any("\u0600" <= c <= "\u06ff" for c in text)


def check_arabic(key, text, problems):
    counted = forms(text)
    if ("%lld" in key) != bool(counted) or counted and list(counted) != FORMS:
        problems.append(f"ar: {key!r} needs the forms {', '.join(FORMS)}")
        return
    for form, one in (counted or {"": text}).items():
        parts = holes(one) if form not in SPELLED_OUT else ["lld"] + holes(one)
        if parts != holes(key):
            problems.append(f"ar: {key!r} {form} has other filled-in parts")
        if holes(apart(one)) != holes(one):
            problems.append(f"ar: {key!r} {form} breaks when it is written for the app")
        if one != key and not is_arabic(one):
            problems.append(f"ar: {key!r} {form} is not in Arabic")
        if re.search(r"[0-9]", one.replace("4.0", "").replace("%1$", "").replace("%2$", "")):
            problems.append(f"ar: {key!r} has a typed number. Saudi Arabia and the Emirates write them differently, so say it in words")
        if re.search(r"[,;?]|\u0640", one.replace("(CC BY 4.0)", "")):
            problems.append(f"ar: {key!r} has a Latin comma or question mark, or a stretched letter")


def entry(language, text):
    """One text in the shape Xcode's string catalog wants."""
    unit = lambda value: {"stringUnit": {"state": "translated", "value": value}}
    if language != "ar":
        return unit(text)
    counted = forms(text)
    if not counted:
        return unit(apart(text))
    if "%2$" not in text:
        return {"variations": {"plural": {form: unit(apart(one)) for form, one in counted.items()}}}
    plural = {form: unit(apart(one).replace("%1$lld", "%arg")) for form, one in counted.items()}
    return {**unit("%#@count@"), "substitutions": {"count": {"argNum": 1, "formatSpecifier": "lld", "variations": {"plural": plural}}}}


def app_texts(problems):
    body = "".join(l for l in (ROOT / "languages/app.txt").read_text(encoding="utf-8").splitlines(True) if not l.startswith("#"))
    out = {}
    for block in body.strip().split("\n\n"):
        lines = [l.replace("\\n", "\n") for l in block.strip().split("\n")]
        if len(lines) != 1 + len(LANGUAGES):
            problems.append(f"app.txt: {lines[0]!r} has {len(lines) - 1} translations")
            continue
        if lines[0] in out:
            problems.append(f"app.txt: {lines[0]!r} is there twice")
        out[lines[0]] = dict(zip(LANGUAGES, lines[1:]))
        for language, text in out[lines[0]].items():
            if language == "ar":
                check_arabic(lines[0], text, problems)
            elif holes(text) != holes(lines[0]):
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
            if word not in words or len(translations) != len(LANGUAGES) or word in out["ja"]:
                problems.append(f"{file.name}: unknown, repeated or incomplete: {line}")
                continue
            for language, text in zip(LANGUAGES, translations):
                if not text or text != text.strip() or text[-1] in ".。" or language == "ar" and re.search("[A-Za-z0-9,;?\u0640]", text):
                    problems.append(f"{language} {word}: empty, or has spaces, a full stop or signs of another language")
                if len(text) > LONGEST[language]:
                    problems.append(f"{language} {word}: {len(text)} long: {text}")
                japanese = any(unicodedata.name(c, "").startswith(("HIRAGANA", "KATAKANA", "CJK")) for c in text)
                if japanese != (language == "ja"):
                    problems.append(f"{language} {word}: wrong alphabet: {text}")
                if is_arabic(text) != (language == "ar"):
                    problems.append(f"{language} {word}: wrong alphabet: {text}")
                # The invisible mark keeps the Arabic full stop in place when the meaning follows an English word.
                out[language][word] = text if language == "ja" else text + ".\u200f" if language == "ar" else text[0].upper() + text[1:] + "."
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
        strings = {k: {"extractionState": "manual", "localizations": {l: entry(l, v) for l, v in t.items() if l in READY}}
                   for k, t in app.items()}
        catalog = {"sourceLanguage": "en", "strings": dict(sorted(strings.items())), "version": "1.0"}
        (built / "Localizable.xcstrings").write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        now = words_in("Resources/words.json")
        sounds = json.loads((ROOT / "languages/sounds.json").read_text(encoding="utf-8"))
        for name, all_ in [("sounds", sounds)] + [(f"meanings-{l}", words[l]) for l in READY]:
            (built / f"{name}.json").write_text(json.dumps({w: t for w, t in all_.items() if w in now}, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")


if __name__ == "__main__":
    main()
