"""Breaks every line of the app's rules, one small change at a time, and lists what `swift test` doesn't notice.
No Mac needed: `python3 ci/break_lines.py`, or with the files to go through. ci/breaks.py does the same for a list of lines in the screens.

What is left at the end is either harmless (then it goes into HARMLESS with the reason) or needs a test."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from queue import Queue
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile

FILES = ["Sources/Core/Diary.swift", "Sources/Core/Moment.swift", "Sources/Core/Word.swift", "Sources/Shared/AppInfo.swift", "Sources/Shared/DiaryStore.swift", "Sources/Shared/Names.swift",
         "Sources/Shared/PlusStatus.swift", "Sources/Shared/WordTime.swift", "Sources/App/AppModel.swift", "Sources/App/Says.swift"]
WORKERS = 4

# (part of the line, what is changed): why nobody could ever see the difference.
HARMLESS = {
    ("words.topics[topic]?.count ?? 0", "?? 1"): "Every topic has words.",
    ("Moment(day: 0, minute: eveningMinute)", "day: 1"): "Only the time shows.",
    ("ratingDay ?? -1000", "-1001"): "Never asked is long ago either way.",
    ("topic.rawValue != seenTopic else { return }", "guard let topic = newestTopic else"): "Saves the same once more.",
    ("diary.entries(through: now.addingTimeInterval(3600)", "3601"): "Anything over ten minutes will do.",
    ("now.addingTimeInterval(days * 86_400)", "86401"): "A few seconds after two weeks.",
    ("changes.filter { $0 > start", "$0 >= start"): "What shows now is in the list already, and nothing is in it twice.",
    ("times.last?.entry", "times.first?.entry"): "No word comes back within two weeks.",
    ("words: words).first { $0.at > Moment(now) }", "words: words).last"): "No two words come within an hour.",
    ("words: words).first { $0.at > Moment(now) }", "$0.at >= Moment(now)"): "A word that is on show already asks for no wait.",
    (" 86_400)", "86401"): "A second a day is lost in the rounding for a hundred years.",
    ("(parts.hour ?? 0)", "?? 1"): "The calendar always knows the hour and the minute.",
    ("return past.last {", "past.first {"): "Each day has each slot once.",
    ("meanings-", "xmeanings-"): "Only in the version with other languages. ArabicTests are for that.",
    ('pairs("sounds")', "xsounds"): "The same.",
    ("sounds: meanings == nil", "meanings != nil"): "The same.",
    ("fatalError(", "xwords"): "Only for whoever broke the file.",
    ("($0.at, $0.slot) < ($1.at, $1.slot)", "<="): "No two words share a time and a slot.",
    ("chosen[..<first]", "chosen[...first]"): "Looks at the first topic twice.",
    ("least[kind] = times", ""): "Only makes it quick, which testTenYearsOpenInUnderTwoSeconds is for.",
    ("let kind = min(slot, 1)", "let kind = "): "Only where to start looking. The two look at the same words until a monthly topic is in.",
    (".max(by: { $0.date < $1.date })", "<= $1.date"): "Two plans never start in the same second.",
    ("?? on.first else { return over }", "?? on.last"): "Both plans still to come: Apple doesn't sell that.",
    ("isBusyDay, at.minute > 0", "at.minute > 1"): "No word comes at 1 minute past midnight.",
    ("isBusyDay: words[$0.at.day, default: 0]", "default: 1"): "Every day in the list has been counted.",
}

STRING = re.compile(r'"(?:\\\((?:[^()]|\([^()]*\))*\)|\\.|[^"\\])*"')
SWAPS = [(r" == ", " != "), (r" != ", " == "), (r" < ", " <= "), (r" <= ", " < "), (r" > ", " >= "), (r" >= ", " > "), (r" && ", " || "), (r" \|\| ", " && "),
         (r"\btrue\b", "false"), (r"\bfalse\b", "true"), (r"\bmin\(", "max("), (r"\bmax\(", "min("), (r"\.first\b", ".last"), (r"\.last\b", ".first"), (r"\.reversed\(\)", ""),
         (r" \+ ", " - "), (r" - ", " + "), (r"(?<=[\s(\[{])!(?=[\w(])", ""), (r"\.\.\.", "..<"), (r"\.\.<", "..."),
         (r"(?<![=<>] )(?<![\w.$])([a-z][\w.]*(?:\([^()]*\))?) \? ", r"!\1 ? ")]


def changes(line):
    """Every broken version of one line."""
    code = line.split("//")[0] if "://" not in line else line
    if not code.strip() or code.strip().startswith(("import", "#", "///", "case ", "@", "enum CodingKeys")) and '"' not in code and "return" not in code:
        return
    strings = [match.span() for match in STRING.finditer(code)]

    def is_text(at):
        return any(a <= at < b for a, b in strings)

    for pattern, new in SWAPS:
        for match in re.finditer(pattern, code):
            if not is_text(match.start()) or "\\(" in code[match.start() - 2:match.start()]:
                yield line[:match.start()] + match.expand(new) + line[match.end():]
    for match in re.finditer(r"(?<![\w.$])\d[\d_]*(?![\w.])", code):
        if not is_text(match.start()):
            yield line[:match.start()] + str(int(match[0].replace("_", "")) + 1) + line[match.end():]
    for a, b in strings:
        if not code[:a].endswith("comment: "):
            yield line[:a + 1] + "x" + line[a + 1:]
    # The whole line gone, or what stands in its braces.
    whole = code.strip()
    is_step = re.match(r"(if|for|guard|[a-zA-Z_][\w.\[\]]*(\(| = | \+= |\?\.))", whole) and not re.match(r"(guard|if).*\b(let|var)\b", whole) and whole.count("{") == whole.count("}") and whole.count("(") == whole.count(")")
    if is_step and not re.match(r"(func|init|return|let|var|case|switch|\w+:)\b", whole):
        yield line[:len(line) - len(line.lstrip())]
    body = re.match(r"(\s*(?:static |private |mutating |nonmutating )*(?:func .*\)|set|didSet) \{ )(.+)( \})$", code.rstrip())
    if body and "->" not in body[1]:
        yield body[1] + body[3]
    # One condition gone from a list of them, or a single one turned around.
    for match in re.finditer(r"\b(if|guard) (.+?)( else)? \{", code):
        parts = conditions(match[2])
        if is_text(match.start()):
            continue
        for index, part in enumerate(parts):
            if re.match(r"(let|var|case)\b", part):
                continue
            kept = parts[:index] + parts[index + 1:] or [f"!({part})"]
            yield line[:match.start(2)] + ", ".join(kept) + line[match.end(2):]


def conditions(text):
    """`a, f(b, c)` is two."""
    parts, depth = [""], 0
    for sign in text:
        depth += (sign in "([{") - (sign in ")]}")
        if sign == "," and depth == 0:
            parts.append("")
        else:
            parts[-1] += sign
    return [part.strip() for part in parts if part.strip()]


def main():
    root, places, jobs, started = Path.cwd(), Queue(), [], []
    for file in sys.argv[1:] or FILES:
        lines = (root / file).read_text(encoding="utf-8").split("\n")
        in_debug = False
        for number, line in enumerate(lines):
            in_debug = line.strip() == "#if DEBUG" or in_debug and line.strip() != "#endif"
            if not in_debug:
                jobs += [(file, number, line, new) for new in dict.fromkeys(changes(line)) if new != line and not any(a in line and (b in new if b else not new.strip()) for a, b in HARMLESS)]
    print(len(jobs), "changes", flush=True)
    folder = Path(tempfile.mkdtemp(prefix="lines"))

    def test(place):
        """What the tests say, and whether they passed. A change can also make them run forever."""
        # A home for each, or they'd write over each other's saved settings.
        with open(place / "said.txt", "w+", errors="replace") as said:
            run = subprocess.Popen(["swift", "test", "-j", "1", "--skip", "testTenYears", "--skip", "testAYearOfPlusIsQuick"], cwd=place, env={**os.environ, "HOME": str(place / "home")}, stdout=said, stderr=said, start_new_session=True)
            try:
                run.wait(600 if not started else 100)
            except subprocess.TimeoutExpired:
                os.killpg(run.pid, signal.SIGKILL)
                run.wait()
            said.seek(0)
            return said.read(), run.returncode == 0

    for number in range(WORKERS):
        place = folder / str(number)
        shutil.copytree(root, place, ignore=shutil.ignore_patterns(".git", ".build", "build", "results", "store"))
        (place / "home").mkdir()
        places.put(place)
    with ThreadPoolExecutor(WORKERS) as pool:
        for said, passed in pool.map(test, list(places.queue)):
            if not passed:
                sys.exit("The tests have to pass before anything is broken.\n" + "\n".join(line for line in said.splitlines() if "error" in line))
        started.append(True)

        def one(job):
            file, number, line, new = job
            place = places.get()
            path = place / file
            before = path.read_text(encoding="utf-8")
            lines = before.split("\n")
            lines[number] = new
            path.write_text("\n".join(lines), encoding="utf-8")
            said, passed = test(place)
            path.write_text(before, encoding="utf-8")
            places.put(place)
            kind = "MISSED" if passed else "NO BUILD" if re.search(r"Sources/.*: error:", said) else "NOTICED"
            if kind == "MISSED":
                print(f"{file}:{number + 1}\n  - {line.strip()}\n  + {new.strip() or '(gone)'}", flush=True)
            return kind

        kinds = list(pool.map(one, jobs))
    print({kind: kinds.count(kind) for kind in sorted(set(kinds))})
    shutil.rmtree(folder)
    sys.exit("MISSED" in kinds)


main()
