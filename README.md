# Duskword (working name)

An iPhone app and widgets that show one new word a day. SwiftUI and WidgetKit, iOS 18 and later.
Its name in the App Store is "Vocabulary Widget: Duskword". Under the icon it says "Duskword".
No server, no account, no ads, no tracking, no outside packages.

**State:** look 2 (Afterglow), logo 2 (Glowing quote), the 25-step workflow, the plan and the price are approved.
The app is built and in testing. Sending it to the App Store needs its own go-ahead.

## What it does

| | Free | Plus ($4.99 a month, or $14.99 a year) |
|---|---|---|
| New words | 1 a day, at midnight | 4 a day: 7 AM, 11 AM, 3 PM, 7 PM |
| Chosen from | 3 levels | 3 levels, 8 topics, and a new topic of 30 words in every monthly update |
| Past words | Last 7 days | All |
| Favorites | A heart on every word, and a list that keeps them for good | The same |
| Widgets, sound | All sizes | All sizes |
| Evening question | From 8 PM the widgets hide the meaning and ask for it | The same |

The prices come up by themselves once ever, on somebody's second day or later, after the word has been on show for 8
seconds (`mayOfferPlus` in `AppModel`). Otherwise they open only when a Plus item is tapped.

Apple's own rating request is asked for after somebody has heard a word to the end, from their second week on, and then not again
for 120 days (`mayAskForRating`). Never in the same visit as the prices.

## Where things are

- `Sources/Core`: the rules, with no screens. `Diary` decides which word shows when. The app and the widgets both use it,
  so they always agree. Only the app writes to it.
- `Sources/Shared`: what the app and the widgets both draw, and what Apple says was paid for.
- `Sources/App`, `Sources/Widget`: the app and the widget.
- `words/`: the word lists by hand. `scripts/build_words.py` checks every word and writes `Resources/words.json`.
- `Sources/Core/Glow.swift`: the 24 colors. Run `python3 scripts/check_glows.py` after changing one. It measures
  whether white text is still readable.
- `next/`: the topics for the coming monthly updates, written and checked, and not in the app. `scripts/add_topic.py` puts the
  next one in. Nothing in the app is locked by date. Plus promises one with every update, so keep at least two ready.
- `store/`: the App Store pictures. `node store/make.js <folder>` makes them for every country.
- `design/`: the approved screens and the code that draws them.

## Languages

The first release is English only. Spanish (Mexico), Portuguese (Brazil), Japanese and Arabic are written and switched off:

- `languages/app.txt` has every text in the app. `languages/meanings/` says what each word means in each language.
  The words and their example sentences stay in English, because these versions are for people learning advanced English.
- `languages/sounds.json` has phonetic signs, /ˈlumɪnəs/, which those versions show instead of LOO-min-us.
  `scripts/build_sounds.py` makes it.
- `python3 scripts/languages.py` finds texts in the code that have no translation, and lines that are missing, too long or
  in the wrong alphabet. It runs on every push, so a new text in the app needs its four translations in the same change.
- `READY` in that script says which ones go live first: Spanish, Portuguese and Arabic.
- Arabic reads from right to left; the English words and sentences in it don't (`english()` in `Sources/Shared/Sora.swift`).
  It has its own letters, Readex Pro in `languages/fonts/`, and six forms for every counted text. Numbers are said in words,
  because Saudi Arabia writes ٧ and the Emirates 7. `languages/fonts/` never goes into the English version.
- To switch them on: `python3 scripts/languages.py --write`, then `xcodegen generate --spec project-languages.yml`.
  Before that goes to the App Store, a fluent reader has to check the payment texts, the store page and 100 words in each language.

Views take `LocalizedStringResource`, names are in `Sources/Shared/Names.swift`, and sentences are never glued together
from parts.

## What is saved

One save, `Diary`, in the space the app and its widgets share. It carries a version number (`Diary.version`).

- An update must open every older save: `testSavesFromEveryVersionOpen` has one from each version.
- A part that can't be read costs only that part. A save that can't be read at all is put aside, not overwritten.
- A word that has been handed out never leaves `Resources/words.json`, because saves point to it by name.
- Past words and favorites can be exported and deleted in Settings, also on free and after Plus has ended.

## Age rating

The app is meant for the lowest rating. `scripts/check_age.py` runs on every push and stops on words, meanings and examples about
the things Apple asks about, such as alcohol, weapons and gambling, also in the topics that still wait. The harmless ones it finds
("a violent storm") were read by hand and are listed in `words/age_checked.txt`.

## Why people come back

There is a new word on their Lock Screen every day, so they meet it each time they pick up the phone, and they open the app
to hear it said or to find one they liked last week.

## Interruptions

| What happens | What the app does | Tested by |
|---|---|---|
| No internet | Everything works except buying. The paid screen says that prices didn't load and offers to try again | `testStoreOutOfReach` |
| A phone call while a word is read aloud | The voice stops. Nothing else was going on. Tap to hear it again | By hand, on a real iPhone |
| The app is closed halfway through setup | It opens again on the first word, with the level kept | `testSetupCarriesOnWhereItStopped`, `testSetupLeftHalfwayCarriesOn` |
| The app is closed halfway through paying | Apple finishes the payment, and Plus turns on by itself, once | `testInterruptedPurchaseFinishesLaterAndOnce` |
| A permission is taken away later | It never asks for one | Nothing to test |
| The iPhone is full | Saves can fail, but the words are worked out from the last save, so the app and the widget go on alike | `testAFullPhoneLosesNothingThatShows` |
| Plus ends | Back to one word a day, with a notice. Topics, favorites and all past words stay saved | `testPlusEndingGoesBackToOneWordAndKeepsEverything`, `testFavoritesStayWhenTheWordIsOldOrThePlanEnds` |
| Low Power Mode, an old iPhone | The widget has 14 days of words ready, and the app keeps time by the clock. No camera, location or background work | Simulators don't show speed or heat: needs a real iPhone |

## Building

`xcodegen generate`, then open `Duskword.xcodeproj`. There is no Mac here, so checks run on GitHub's Mac:
change `ci/mac-run.txt` and push to main. Its first line picks the Macs (`26`, `27` or both), the second the steps
(`all`, or any of `tests store old small big duo pad taps release`), and the third, if there is one, single tests.
`ci/mac.sh` says what each step does. Macs are scarce, so run only what a change needs. The words, the schedule, the save
file, what Apple's answers about a plan mean and what the screens say are tested on Linux on every push (`swift test`).

Do the tests notice a mistake? Two scripts make mistakes on purpose, one at a time, and list the ones that no test noticed:

- `python3 ci/break_lines.py` changes every line of the rules in small ways. Needs Swift but no Mac, and takes about an hour.
- `ci/breaks.py`, the step `breaks`, does the same for a list of lines in the screens and in what is asked of Apple. A new
  condition, number, save or message in a screen gets a line there.

A full run is too long for two jobs, so `26-b`, `27-b` and `27-c` can take a share of the steps (`small@26-b`).
Results land on the `check-results-26`, `check-results-26-b` (and so on) branches, which are public like the rest of this repo.

To open one screen with sample history, launch a debug build with `-demo past` (names are in `Sources/App/Demo.swift`).

## Before launch

- The privacy, help and terms pages in `AppInfo` are live. If the app starts to keep, ask for or send anything new, they change too.
- The products `duskword.plus.monthly` and `duskword.plus.yearly` have to be made in App Store Connect, in one subscription group
  with yearly ranked first, so that going to yearly happens at once and going to monthly waits for the renewal.
- The name has had no trademark check.

## Credits

Open English WordNet (CC BY 4.0), Princeton WordNet, CMU Pronouncing Dictionary, Sora typeface (OFL).
Full texts are in `Resources/Licenses.txt`, which the app also shows.
