"""Breaks the app on purpose, one line at a time, and checks that a test notices: `python3 ci/breaks.py <id of a simulator>`.
The five kinds are the ones customers would mind most: the free limit, paying, saving, dates and counts, and layout."""
from pathlib import Path
import subprocess
import sys

MODEL, LASTING, WALK, BUY, SHOP = "DuskwordTests/ModelTests", "DuskwordTests/LastingTests", "DuskwordUITests/WalkthroughTests", "DuskwordUITests/BuyingTests", "DuskwordTests/PurchaseTests"
SAYS, APP, SCREENS = "Sources/App/Says.swift", "Sources/App/AppModel.swift", "Sources/App/Screens/"

BREAKS = [
    ("free: the widget keeps four words after Plus", "Sources/Shared/WordTime.swift", "to: end, at: now, in: zone", "to: end.map { _ in .distantFuture }, at: now, in: zone", LASTING),
    ("free: an eighth day in Past words", "Sources/Core/Diary.swift", "$0.at.day > now.day - Self.freeDays", "$0.at.day >= now.day - Self.freeDays", MODEL),
    ("free: Settings says 4 words to everybody", SAYS, "{ isPlus ? \"\\(4.formatted())\"", "{ !topics.isEmpty ? \"\\(4.formatted())\"", MODEL),
    ("free: topics can be picked without Plus", SCREENS + "Topics.swift", "if model.isPlus { picked =", "if !model.isSettingUp { picked =", WALK + "/testFreeFromFirstOpen"),
    ("free: Past words doesn't say that 7 days are free", SCREENS + "Words.swift", "if !model.isPlus {", "if model.isPlus {", WALK + "/testAMonthLaterOnFree"),
    ("paying: a canceled yearly plan renews", SAYS, "Your yearly plan is canceled. Plus stays on until", "Your yearly plan renews on", MODEL),
    ("paying: Settings swaps renews and ends", SAYS, "return status.renews ?", "return !status.renews ?", MODEL),
    ("paying: the yearly price renews every month", SCREENS + "Plus.swift", "Renews every year at", "Renews every month at", WALK + "/testWhatTheScreensSay"),
    ("paying: a canceled plan counts as renewing", "Sources/Shared/PlusStatus.swift", "status.renews = info.willAutoRenew", "status.renews = true", BUY + "/testACanceledPlanSaysWhenItEnds"),
    ("paying: a failed payment is not mentioned", "Sources/Shared/PlusStatus.swift", "state == .inGracePeriod", "state == .revoked", SHOP + "/testFailedCardAtRenewal"),
    ("saving: only new words are saved, not choices", APP, "new != store.load()", "new.past != store.load()?.past", MODEL),
    ("saving: a plan is forgotten when the app closes", APP, "if had != has { store.defaults.set(has, forKey: \"hadPlus\") }", "", MODEL),
    ("saving: the widget ignores the evening switch", "Sources/Shared/WordTime.swift", "asks: store.asksInTheEvening", "asks: true", LASTING),
    ("dates: a word's own page is a day late", "Sources/App/Style.swift", "var longDay: String { date()", "var longDay: String { Moment(day: day + 1, minute: minute).date()", MODEL),
    ("dates: a week ago shows a weekday", SAYS, "at.day > today - 7", "at.day >= today - 7", MODEL),
    ("dates: the plan's date is a day early", SAYS, "let until = end.formatted", "let until = end.addingTimeInterval(-86_400).formatted", MODEL),
    ("counts: a topic says 3 words", SCREENS + "Topics.swift", "\\(words.count) \\(topic.inSentence)", "\\(words.prefix(3).count) \\(topic.inSentence)", WALK + "/testWhatTheScreensSay"),
    ("layout: a word's meaning is cut to one line", "Sources/App/Style.swift", "Text(word.meaning).font(.sora(24, .semibold)).tight(0.4)", "Text(word.meaning).font(.sora(24, .semibold)).tight(0.4).lineLimit(1)", "DuskwordUITests/AuditTests/testEveryScreen"),
]


def xcodebuild(log, *arguments):
    with open(log, "w") as file:
        return subprocess.run(["xcodebuild", *arguments, "-project", "Duskword.xcodeproj", "-scheme", "Duskword", "-derivedDataPath", "build"], stdout=file, stderr=subprocess.STDOUT).returncode == 0


def notices(number, name, file, old, new, test):
    path = Path(file)
    code = path.read_text(encoding="utf-8")
    if code.count(old) != 1:
        return f"STALE    {name}: the line is no longer there"
    path.write_text(code.replace(old, new), encoding="utf-8")
    try:
        if not xcodebuild(f"results/break-{number}-build.log", "build-for-testing", "-destination", "generic/platform=iOS Simulator", "CODE_SIGN_IDENTITY=-", "CODE_SIGNING_REQUIRED=NO", "COMPILER_INDEX_STORE_ENABLE=NO"):
            return f"NO BUILD {name}"
        log = Path(f"results/break-{number}.log")
        xcodebuild(log, "test-without-building", "-destination", f"id={sys.argv[1]}", "-parallel-testing-enabled", "NO", f"-only-testing:{test}")
        errors = [line.split("error: ")[1] for line in log.read_text(errors="replace").splitlines() if ".swift:" in line and "error: " in line]
        return f"NOTICED  {name}: {errors[0][:200]}" if errors else f"MISSED   {name}"
    finally:
        path.write_text(code, encoding="utf-8")


said = []
for number, item in enumerate(BREAKS, 1):
    said.append(notices(number, *item))
    print(said[-1], flush=True)
    Path("results/breaks.txt").write_text("\n".join(said) + "\n", encoding="utf-8")
sys.exit(any(not line.startswith("NOTICED") for line in said))
