#!/usr/bin/env python3
"""Finds words, meanings and examples that would raise the app's age rating at Apple, also in the topics that still wait.
Apple asks about alcohol, tobacco, drugs, weapons, violence, sex, gambling, horror, crude language and medical advice."""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
ASKED = {
    "alcohol, tobacco or drugs": r"drunk\w*|inebriat\w*|intoxicat\w*|spirits|liqueurs?|sommeliers?|aperitifs?|nightcaps?|wines?|beers?|whisk(e)?y|alcohol\w*|liquors?|cocktails?|vodka|rum|gin|champagne|brandy|punch|cider|ale|booze|tavern|pub|sober\w*|tipsy|hangover|toast(ed|s)? to|smok(es?|ed|er|ing)|tobacco|cigar\w*|pipe|drugs?|opium|narcotic\w*|drinks?|drinking|bar",
    "weapons": r"guns?|swords?|rifles?|pistols?|bombs?|weapons?|knife|knives|daggers?|bullets?|cannons?|arrows?|spears?|missiles?|shot",
    "violence": r"kill\w*|murder\w*|blood\w*|stab\w*|massacre\w*|slaughter\w*|corpses?|tortur\w*|wounds?|wounded|wars?|battles?|soldiers?|army|assault\w*|beaten|punched|strangl\w*|execut(ed|ion)|violen\w*|fights?|fought|attack\w*",
    "sex": r"sex\w*|lust\w*|seduc\w*|erotic\w*|nude\w*|naked\w*|lewd\w*|lascivious\w*|prostitut\w*|mistress\w*|adulter\w*|affairs?|orgy|lover'?s?",
    "gambling": r"gambl\w*|casinos?|bets?|poker|wager\w*|lotter(y|ies)|jackpot|dice",
    "horror": r"ghosts?|demons?|devil\w*|haunt\w*|horror\w*|corpse|graves?|terror\w*|monster\w*|death|dead",
    "crude language": r"damn\w*|hell|bastard\w*|crap\w*",
    "medical": r"medicines?|doses?|symptoms?|diagnos\w*|pills?|overdose\w*|suicid\w*",
}
# Read by hand and fine as they are: the word means something else there, or nothing in it is one of Apple's subjects.
FINE = set((ROOT / "words/age_checked.txt").read_text(encoding="utf-8").splitlines())


def main():
    found = 0
    for name in ("Resources/words.json", "next/words.json"):
        for topic, words in json.loads((ROOT / name).read_text(encoding="utf-8")).items():
            for word in words:
                for subject, pattern in ASKED.items():
                    hit = re.search(rf"\b({pattern})\b", f'{word["w"]} | {word["m"]} | {word["e"]}', re.I)
                    if hit and f'{word["w"]}: {hit[0].lower()}' not in FINE:
                        found += 1
                        print(f'{subject}: {word["w"]}: {hit[0].lower()}  [{topic}] {word["m"]} {word["e"]}')
    print(found, "to look at")
    sys.exit(found > 0)


if __name__ == "__main__":
    main()
