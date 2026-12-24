#!/usr/bin/env python3
"""Checks the word lists and writes Resources/words.json, and next/words.json for the topics that wait in next/topics.txt.

usage: build_words.py <cmudict.dict> <wordnet lookup json>
The lookup json maps each word to {part of speech: [[definition, members], ...]},
taken from the Open English WordNet source files.
"""
import json, random, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LEVELS = ["familiar", "sharp", "rare"]
TOPICS = ["work", "people", "feelings", "debate", "food", "nature", "arts", "exams"]
# One new topic a month for Plus, in order.
MONTHS = ["money", "romance", "weather", "travel", "law", "sea"]
PER_LEVEL, PER_TOPIC, PER_MONTH = 366, 120, 30
SIZE = {**dict.fromkeys(LEVELS, PER_LEVEL), **dict.fromkeys(TOPICS, PER_TOPIC), **dict.fromkeys(MONTHS, PER_MONTH)}
WN_POS = {"a": {"a", "s"}, "n": {"n"}, "v": {"v"}, "d": {"r"}}
VOWELS = {"AA", "AE", "AH", "AO", "AW", "AY", "EH", "ER", "EY", "IH", "IY", "OW", "OY", "UH", "UW"}
ONSETS = {tuple(x.split()) for x in (
    "P R|P L|B R|B L|T R|T W|D R|D W|K R|K L|K W|G R|G L|G W|F R|F L|TH R|TH W|SH R|S P|S T|S K|S M|S N|S W|S L|S F|"
    "S P R|S P L|S T R|S K R|S K W|P Y|B Y|K Y|F Y|M Y|V Y|HH Y|G Y|S P Y|S K Y").split("|")}
# The first words a new person meets. The rest of each list is shuffled.
FIRST = {
    "familiar": ["candid"], "rare": ["susurrus"],
    "sharp": ["luminous", "ebullient", "lofty", "terse", "ephemeral", "meander", "quell"],
    "work": ["nexus"], "food": ["piquant", "succulent", "al dente"], "nature": ["verdant"],
    "money": ["windfall", "largesse", "tycoon"], "romance": ["besotted", "tryst", "swoon"], "weather": ["blustery", "cloudburst", "cirrus"],
    "travel": ["odyssey", "saunter", "wayfarer"], "law": ["alibi", "loophole", "acquit"], "sea": ["maritime", "undertow", "adrift"],
}
CONS = {"HH": "h", "JH": "j", "DH": "th", "TH": "th", "NG": "ng", "SH": "sh", "ZH": "zh", "CH": "ch"}


def respell(arpa, word):
    """CMU phones to a readable respelling, e.g. T IY1 T ER0 -> TEE-ter."""
    ph = []
    raw = arpa.split()
    for i, p in enumerate(raw):
        nxt = raw[i + 1] if i + 1 < len(raw) else ""
        # caress: K ER0 EH1 S reads better as kuh-RES than ker-ES
        ph += ["AH0", "R"] if p == "ER0" and nxt[-1:] in ("1", "2") else [p]
    # spelling tells us which weak vowel to show at the end: avid, placid, crescent
    if ph[-2:] == ["AH0", "D"] and word.endswith("id"):
        ph[-2] = "IH0"
    if ph[-2:] == ["AH0", "T"] and re.search("(it|et|ate)$", word):
        ph[-2] = "IH0"
    if ph[-3:] == ["AH0", "S", "T"] and word.endswith("ist"):
        ph[-3] = "IH0"
    idx = [i for i, p in enumerate(ph) if p[:2] in VOWELS and p[-1].isdigit()]
    parts, start = [], 0
    for n, i in enumerate(idx):
        if n + 1 == len(idx):
            end = len(ph)
        else:
            nxt = idx[n + 1]
            cluster = ph[i + 1:nxt]
            keep = len(cluster)
            for k in range(len(cluster) + 1):
                rest = tuple(cluster[k:])
                if len(rest) == 0 or (len(rest) == 1 and rest[0] != "NG") or rest in ONSETS:
                    keep = k
                    break
            v, stress = ph[i][:2], ph[i][-1]
            lax = v in {"AE", "EH", "IH", "UH", "AA"} or (v == "AH" and stress != "0")
            if keep == 0 and cluster and lax and (stress != "0" or v in {"AE", "EH"}):
                if len(cluster) == 1 and ph[nxt][-1] == "1" and v != "AE":
                    keep = 0
                elif len(cluster) == 1 or cluster[0] == "S" or cluster[1] in {"Y", "R", "L", "W"}:
                    keep = 1
            if keep == 0 and v == "AO" and cluster and cluster[0] == "R":
                keep = 1
            end = i + 1 + keep
        parts.append((ph[start:i], ph[i], ph[i + 1:end]))
        start = end
    out, done = [], False
    for onset, vowel, coda in parts:
        v, stress = vowel[:2], vowel[-1]
        coda = list(coda)
        c = {"AA": "ah", "AE": "a", "AH": "u" if coda else "uh", "AO": "aw", "AW": "ow", "AY": "y",
             "EH": "e" if coda else "eh", "ER": "ur" if stress != "0" else "er", "EY": "ay",
             "IH": "i" if coda else "ih", "IY": "ee", "OW": "oh", "OY": "oy", "UH": "oo", "UW": "oo"}[v]
        if coda and coda[0] == "R":
            c = {"AA": "a", "AO": "o", "EH": "ai", "IH": "ee"}.get(v, c)
        elif coda and v == "AA" and "o" in word:
            c = "o"
        if v == "AY" and not onset:
            c = "eye"
        s = "".join(CONS.get(x, x.lower()) for x in onset) + c + "".join(CONS.get(x, x.lower()) for x in coda)
        strong = stress == "1" and len(parts) > 1 and not done
        done = done or strong
        out.append(s.upper() if strong else s)
    return "-".join(out)


def load_cmu(path):
    d = {}
    for line in open(path, encoding="utf-8"):
        w, *ph = line.split("#")[0].split()
        d.setdefault(re.sub(r"\(\d\)", "", w), []).append(" ".join(ph))
    return d


def pick(prons, word, part):
    if word.endswith("ate") and len(prons) > 1:
        for p in prons:
            if p.endswith("EY2 T") == (part == "v"):
                return p
    return prons[0]


def stem(w):
    w = w.lower()
    return w[:max(4, len(w) - 2)] if len(w) > 5 else w[:4]


def main():
    cmu, wn = load_cmu(sys.argv[1]), json.load(open(sys.argv[2]))
    say = {}
    for line in open(ROOT / "words/say.txt", encoding="utf-8"):
        w, s = line.split()
        say[w.replace("_", " ")] = s
    to_sharp = set((ROOT / "words/to_sharp.txt").read_text().split())
    lists = {k: [] for k in SIZE}
    problems, seen = [], {}
    for f in sorted((ROOT / "words").glob("*.txt")):
        if f.name in ("say.txt", "to_sharp.txt", "age_checked.txt"):
            continue
        name = re.sub(r"\d|topic_|month_|\.txt", "", f.name)
        for line in f.read_text(encoding="utf-8").splitlines():
            bits = line.split("|")
            if len(bits) != 5:
                problems.append(f"{f.name}: bad line {line}")
                continue
            w, part, meaning, example, glow = bits
            key = "sharp" if name == "familiar" and w in to_sharp else name
            bad = []
            if w in seen:
                bad.append("repeated in " + seen[w])
            seen[w] = f.name
            if w not in wn:
                bad.append("not in WordNet")
            elif not WN_POS[part] & set(wn[w]):
                bad.append(f"part {part} but WordNet has {sorted(wn[w])}")
            if w in say:
                pron = say[w]
            elif w in cmu:
                pron = respell(pick(cmu[w], w, part), w)
            else:
                pron = ""
                bad.append("no pronunciation")
            if len(meaning) > 50:
                bad.append(f"meaning is {len(meaning)} long")
            if len(example) > 60:
                bad.append(f"example is {len(example)} long")
            if not re.search(r'[.!?]"?$', example) or not meaning.endswith("."):
                bad.append("no full stop")
            if stem(w) in meaning.lower():
                bad.append("meaning repeats the word")
            if stem(w) not in example.lower():
                bad.append("example lacks the word")
            if not re.fullmatch("[A-X]", glow):
                bad.append("bad glow")
            if bad:
                problems.append(f"{w}: {', '.join(bad)}")
            lists[key].append(dict(w=w, p=part, s=pron, m=meaning, e=example.replace("'", "’"), g=glow))
    for k, v in lists.items():
        if len(v) < SIZE[k]:
            problems.append(f"{k}: only {len(v)} of {SIZE[k]}")
    print("\n".join(problems))
    print({k: len(v) for k, v in lists.items()})
    if problems:
        sys.exit(f"{len(problems)} problems, nothing written")
    out = {}
    for k, v in lists.items():
        # The app's first name. Another text here would hand out other words in another order.
        rng = random.Random("aptword " + k)
        rng.shuffle(v)
        first = FIRST.get(k, [])
        v.sort(key=lambda d: first.index(d["w"]) if d["w"] in first else len(first))
        v = v[:SIZE[k]]
        for d in v:
            d["m"] = d["m"].replace("'", "’")
        out[k] = v
    waiting = {l.split("|")[0] for l in (ROOT / "next/topics.txt").read_text(encoding="utf-8").splitlines()}
    for file, ahead in (("Resources/words.json", False), ("next/words.json", True)):
        part = {k: v for k, v in out.items() if (k in waiting) == ahead}
        (ROOT / file).write_text(json.dumps(part, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
        print("wrote", sum(map(len, part.values())), "words to", file)


if __name__ == "__main__":
    main()
