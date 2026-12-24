#!/usr/bin/env python3
"""Moves the first topic in next/ into the app, for this month's update. See next/README.md."""
import json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
KEEP = 2


def edit(file, old, new):
    text = (ROOT / file).read_text(encoding="utf-8")
    if text.count(old) != 1:
        sys.exit(f"{file}: expected one {old!r}")
    (ROOT / file).write_text(text.replace(old, new), encoding="utf-8")


def write(file, lists):
    (ROOT / file).write_text(json.dumps(lists, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")


def main():
    first, *rest = (ROOT / "next/topics.txt").read_text(encoding="utf-8").splitlines()
    if len(rest) < KEEP:
        sys.exit(f"Only {len(rest)} topics would be left. Write more first, so that at least {KEEP} are always ready.")
    topic, name, glow, *translations = first.split("|")
    edit("Sources/Core/Word.swift", "    // The next monthly topic goes here.\n", f"    case {topic}\n    // The next monthly topic goes here.\n")
    edit("Sources/Core/Word.swift", "/* next */]", f".{topic}, /* next */]")
    edit("Sources/Shared/Names.swift", "        // The next monthly topic goes here.\n",
         f'        case .{topic}: String(localized: "{name}", comment: "A topic")\n        // The next monthly topic goes here.\n')
    edit("Sources/App/Screens/Topics.swift", "        // The next monthly topic goes here.\n",
         f'        case .{topic}: .mood("{glow}")\n        // The next monthly topic goes here.\n')
    edit("languages/app.txt", "\n\nexam\n", "\n\n" + "\n".join([name, *translations]) + "\n\nexam\n")
    app, ahead = (json.loads((ROOT / f).read_text(encoding="utf-8")) for f in ("Resources/words.json", "next/words.json"))
    app[topic] = ahead.pop(topic)
    write("Resources/words.json", app)
    write("next/words.json", ahead)
    (ROOT / "next/topics.txt").write_text("\n".join(rest) + "\n", encoding="utf-8")
    print(f"{name} is in the app, with {len(app[topic])} words. Still waiting: {len(rest)}")


if __name__ == "__main__":
    main()
