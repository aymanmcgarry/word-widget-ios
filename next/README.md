# Topics for the next updates

Plus promises a new topic of 30 words in every monthly update. These are written and checked, and are not in the app.
`topics.txt` has them in order: `id|name|glow|Spanish (Mexico)|Portuguese (Brazil)|Japanese|Arabic`. `words.json` has their words.

- For an update: `python3 scripts/add_topic.py` moves the first one into the app. Then run every check and send the update.
- It stops when fewer than 2 would be left. Write more first: `words/month_<id>.txt`, a line in `topics.txt`, the meanings in
  `languages/meanings/months.txt`, then `scripts/build_words.py` and `scripts/build_sounds.py`.
- On every push, Linux adds the next topic to a copy of the app and runs the tests on it, so next month's update is known to work.
