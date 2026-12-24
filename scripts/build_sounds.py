#!/usr/bin/env python3
"""Writes languages/sounds.json: how to say each word in the phonetic signs that dictionaries use, /ˈlumɪnəs/.

usage: build_sounds.py <cmudict.dict>
The English app shows LOO-min-us instead, which only helps people who already read English.
"""
import json, re, sys

from build_words import ONSETS, ROOT, load_cmu, pick

VOWELS = {"AA": "ɑ", "AE": "æ", "AH": "ʌ", "AO": "ɔ", "AW": "aʊ", "AY": "aɪ", "EH": "ɛ", "ER": "ɝ", "EY": "eɪ", "IH": "ɪ", "IY": "i",
          "OW": "oʊ", "OY": "ɔɪ", "UH": "ʊ", "UW": "u"}
CONSONANTS = {"CH": "tʃ", "DH": "ð", "G": "ɡ", "HH": "h", "JH": "dʒ", "NG": "ŋ", "R": "r", "SH": "ʃ", "TH": "θ", "Y": "j", "ZH": "ʒ"}
# The hand-written ones in words/say.txt, turned into signs piece by piece: the start, the vowel, the end.
SAID_VOWELS = {"ah": "ɑ", "a": "æ", "uh": "ə", "u": "ʌ", "aw": "ɔ", "ow": "aʊ", "y": "aɪ", "eye": "aɪ", "e": "ɛ", "eh": "ɛ", "ur": "ɝ", "er": "ɚ", "ay": "eɪ",
               "i": "ɪ", "ih": "ɪ", "ee": "i", "oh": "oʊ", "o": "ɑ", "oy": "ɔɪ", "oo": "u", "ar": "ɑr", "or": "ɔr", "air": "ɛr", "ai": "ɛ", "eer": "ɪr", "oor": "ʊr"}
SAID = {"ch": "tʃ", "j": "dʒ", "sh": "ʃ", "zh": "ʒ", "th": "θ", "ng": "ŋ", "y": "j", "g": "ɡ", "wh": "w", "ck": "k", "c": "k"}
SAID_VOWEL = re.compile("eye|eer|oor|air|ah|aw|ow|ay|eh|ur|er|ih|ee|oh|oy|oo|uh|ar|or|ai|a|e|i|o|u|(?<![aeou])y(?![aeiou])")
# Where the rules above get it wrong.
BY_HAND = {
    "slake": "sleɪk", "yield": "jild", "suave": "swɑv", "gouache": "ɡwɑʃ", "copse": "kɑps", "awe": "ɔ", "qualm": "kwɑm", "brink": "brɪŋk",
    "savoir-faire": "ˌsævwɑrˈfɛr", "croissant": "krəˈsɑnt", "ragout": "ræˈɡu", "ennui": "ˌɑnˈwi",
    "swashbuckler": "ˈswɑʃˌbʌklɚ", "landlubber": "ˈlændˌlʌbɚ", "bankrupt": "ˈbæŋkˌrʌpt", "peregrination": "ˌpɛrəɡrəˈneɪʃən", "congruent": "ˈkɑŋɡruənt",
}


def sign(phone):
    kind, stress = re.fullmatch(r"([A-Z]+)(\d?)", phone).groups()
    if kind == "AH" and stress == "0":
        return "ə"
    if kind == "ER" and stress == "0":
        return "ɚ"
    return VOWELS.get(kind) or CONSONANTS.get(kind) or kind.lower()


def from_cmu(arpa):
    phones = arpa.split()
    vowels = [i for i, p in enumerate(phones) if p[-1].isdigit()]
    starts = [0]
    for a, b in zip(vowels, vowels[1:]):
        between = phones[a + 1:b]
        # The next syllable takes as many consonants as can start an English word.
        cut = next(k for k in range(len(between) + 1) if len(between[k:]) == 0 or (len(between[k:]) == 1 and between[k] != "NG") or tuple(between[k:]) in ONSETS)
        starts.append(a + 1 + cut)
    out = ""
    for start, end, vowel in zip(starts, starts[1:] + [len(phones)], vowels):
        mark = {"1": "ˈ", "2": "ˌ"}.get(phones[vowel][-1], "") if len(vowels) > 1 else ""
        out += mark + "".join(map(sign, phones[start:end]))
    return out


def from_said(said):
    parts, out = said.split("-"), ""
    for part in parts:
        low = part.lower()
        m = SAID_VOWEL.search(low)
        if not m:
            sys.exit(f"cannot read {said}")
        letters = lambda s: re.sub("ch|sh|zh|th|ng|wh|ck|.", lambda x: SAID.get(x[0], x[0]), s)
        strong, vowel = part.isupper() and len(parts) > 1, SAID_VOWELS[m[0]]
        # The weak "u" of LOO-min-us, but not the clear one of un-TORD.
        if m[0] == "u" and not strong and out:
            vowel = "ə"
        out += ("ˈ" if strong else "") + letters(low[:m.start()]) + vowel + letters(low[m.end():])
    return out


def main():
    cmu, sounds = load_cmu(sys.argv[1]), {}
    said = dict(l.replace("_", " ").rsplit(None, 1) for l in (ROOT / "words/say.txt").read_text(encoding="utf-8").splitlines() if l.strip())
    for words in json.loads((ROOT / "Resources/words.json").read_text(encoding="utf-8")).values():
        for d in words:
            w = d["w"]
            sounds[w] = "/" + (BY_HAND.get(w) or (from_said(said[w]) if w in said else from_cmu(pick(cmu[w], w, d["p"])))) + "/"
    (ROOT / "languages/sounds.json").write_text(json.dumps(sounds, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    if "--show" in sys.argv:
        print("\n".join(f"{w} {said[w]} {s}" for w, s in sounds.items() if w in said))
        print("---", *[f"{w}{s}" for w, s in list(sounds.items())[::25]])


if __name__ == "__main__":
    main()
