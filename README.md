# Aptword (working name)

An iPhone app and widgets that show one new word a day. SwiftUI and WidgetKit, iOS 18 and later.
No server, no account, no ads, no tracking, no outside packages.

**State:** look 2 (Afterglow), logo 2 (Glowing quote), the 25-step workflow, the plan and the price are approved.
The app is built. All 25 schedule and purchase tests pass on the iOS 26.2 simulator, and the widget was added to a
simulated Home Screen. Sending it to the App Store needs its own go-ahead.

## What it does

| | Free | Plus ($14.99 a year, or $24.99 once) |
|---|---|---|
| New words | 1 a day, at midnight | 4 a day: 7 AM, 11 AM, 3 PM, 7 PM |
| Chosen from | 3 levels | 3 levels and 8 topics |
| Past words | Last 7 days | All |
| Widgets, sound | All sizes | All sizes |

## Where things are

- `Sources/Core`: the rules, with no screens. `Diary` decides which word shows when. The app and the widgets both use it,
  so they always agree. Only the app writes to it.
- `Sources/Shared`: what the app and the widgets both draw, and what Apple says was paid for.
- `Sources/App`, `Sources/Widget`: the app and the widget.
- `words/`: the word lists by hand. `scripts/build_words.py` checks every word and writes `Resources/words.json`.
- `Sources/Core/Glow.swift`: the 24 colors. Run `python3 scripts/check_glows.py` after changing one. It measures
  whether white text is still readable.
- `design/`: the approved screens and the code that draws them.

## Building

`xcodegen generate`, then open `Aptword.xcodeproj`. There is no Mac here, so checks run on GitHub's Mac:
change `ci/mac-run.txt` and push to main. Its first line picks the Macs (`26`, `27` or both), the second the steps
(`all`, or any of `tests old small big duo pad taps release`), and the third, if there is one, single tests.
`ci/mac.sh` says what each step does. Macs are scarce, so run only what a change needs. The words, the schedule and the
save file are tested on Linux on every push (`swift test`).

Results land on the `check-results-26` and `check-results-27` branches, which are public like the rest of this repo.

To open one screen with sample history, launch a debug build with `-demo past` (names are in `Sources/App/Demo.swift`).

## Before launch

- The privacy, help and terms pages in `AppInfo` are live. If the app starts to keep, ask for or send anything new, they change too.
- The products `aptword.plus.yearly` and `aptword.plus.once` have to be made in App Store Connect.
- The name has had no trademark check.

## Credits

Open English WordNet (CC BY 4.0), Princeton WordNet, CMU Pronouncing Dictionary, Sora typeface (OFL).
Full texts are in `Resources/Licenses.txt`, which the app also shows.
