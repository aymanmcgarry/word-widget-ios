"""Finds the texts people read in the app's code, as translation keys: "Hear \\(word.text)" becomes "Hear %@"."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parent.parent
FILES = ["Sources/App/Style.swift", "Sources/App/AppModel.swift", "Sources/App/Says.swift", "Sources/Shared/Names.swift", "Sources/Shared/WidgetFaces.swift",
         "Sources/Widget/WordWidget.swift", *sorted(str(p.relative_to(ROOT)) for p in (ROOT / "Sources/App/Screens").glob("*.swift"))]
# Whole numbers. Everything else that is filled in is text.
NUMBERS = {"Topic.allCases.count", "topics.count", "words.count", "model.words.topics[topic]?.count ?? 0"}
# Strings that nobody reads: names of pictures, settings, links and sample words.
SKIP = re.compile(r"systemName:|forKey|identifier\(|Identifier\(|forResource|rawValue|\.word\(|BigWord\(text: \"|\.mood\(\"|URL\(string|samples: |kind: \"")


def literals(code):
    """Every string literal with the code around it, keeping \\( ) together."""
    i = 0
    while (i := code.find('"', i)) >= 0:
        start, i, depth = i, i + 1, 0
        while depth or code[i] != '"':
            if not depth and code[i] == "\\" and code[i + 1] == "(":
                depth, i = 1, i + 2
                continue
            if depth:
                depth += {"(": 1, ")": -1}.get(code[i], 0)
            elif code[i] == "\\":
                i += 1
            i += 1
        yield start, code[start + 1:i]
        i += 1


def key(text):
    out, i = "", 0
    while i < len(text):
        if text.startswith("\\(", i):
            j, depth = i + 2, 1
            while depth:
                depth += {"(": 1, ")": -1}.get(text[j], 0)
                j += 1
            out += "%lld" if text[i + 2:j - 1] in NUMBERS else "%@"
            i = j
        else:
            out += text[i]
            i += 1
    return out.replace("\\n", "\n").replace("\\", "")


def texts():
    found = {}
    for file in FILES:
        code = re.sub(r"(?m)^\s*///?.*$|(?<=\s)// .*$", "", (ROOT / file).read_text())
        for at, text in literals(code):
            line = code[code.rfind("\n", 0, at) + 1:code.find("\n", at)]
            before = code[max(code.rfind("\n", 0, at) + 1, at - 60):at]
            if "comment: " in before[-12:] or not re.search(r"[A-Za-z]", re.sub(r"%(@|lld)", "", key(text))) or SKIP.search(before[-34:] + '"'):
                continue
            found.setdefault(key(text), f"{Path(file).name}: {line.strip()[:90]}")
    return found


if __name__ == "__main__":
    for k, where in texts().items():
        print(repr(k), "|", where)
