# Word a day widget for iPhone

Working name: Aptword. One word on the Home Screen and Lock Screen, with its meaning, an example and how to say it.

**Status: design only. There is no app code yet.** Nothing gets built until the logo and the plan are approved. Look 2 (Afterglow) and the price are approved.

- [Looks, logos and the full workflow](https://claude.ai/artifact/WnwAUTUXnR6VQ5e64XPhar)
- [A-to-Z plan](https://claude.ai/artifact/KGGwHcM4LT7MAeuDcFS7s2)

## Rules

- Free: 1 word a day, 3 levels, every widget size, sound and the last 7 days. No ads, account, notifications or permissions.
- Plus: 4 words a day, 8 topics and all past words. Approved price: $14.99 a year or $24.99 once.
- SwiftUI, WidgetKit and StoreKit 2. No server and no third-party packages, so it costs $0 to run.
- Mac builds are started by hand and use only GitHub's free minutes, which are shared with the other apps.

## Word sources

- [Open English WordNet](https://github.com/globalwordnet/english-wordnet), CC BY 4.0. The app must credit it and Princeton WordNet.
- [CMU Pronouncing Dictionary](https://github.com/cmusphinx/cmudict). The app must include its license notice.
- Definitions and examples are rewritten for the app. Each word is checked against WordNet. Words missing from the CMU dictionary need a pronunciation written by hand.

## Design files

`design/` holds the pictures, and `design/source/` the scripts that draw them (`build.py` makes the boards, `shot.js` photographs them). The scripts still use working paths under `/tmp/v`.
