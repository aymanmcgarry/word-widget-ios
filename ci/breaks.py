"""Breaks the lines that only a Mac can test, one at a time, and checks that a test notices: `python3 ci/breaks.py <id of a simulator>`.
Everything in the screens that has a condition, a number, a save or a message, and what is asked of Apple. The rules
themselves are broken line by line by ci/break_lines.py, which needs no Mac.

All of them go into one build, which breaks nothing until BREAK says which one. `python3 ci/breaks.py --write` only puts them in.
Not here, because no test can read it: pure looks, such as the lock on a topic. The pictures and Apple's check are for those."""
from pathlib import Path
import os
import subprocess
import sys

WALK, BUY, SHOP = "DuskwordUITests/WalkthroughTests/", "DuskwordUITests/BuyingTests/", "DuskwordTests/PurchaseTests/"
SCREENS = "Sources/App/Screens/"
TOPICS, SETTINGS, WORDS, PLUS, SETUP, EVENING = (SCREENS + name + ".swift" for name in ["Topics", "Settings", "Words", "Plus", "Setup", "Evening"])
STYLE, APP, SHOPKEEPER, APPLE = "Sources/App/Style.swift", "Sources/App/DuskwordApp.swift", "Sources/App/Purchases.swift", "Sources/Shared/ApplePurchases.swift"
FACES, TIMELINE = "Sources/Shared/WidgetFaces.swift", "Sources/Shared/WidgetTimeline.swift"
MODEL, LOOK = "Sources/App/AppModel.swift", "DuskwordTests/WidgetLookTests/"

# File, what stands there, what it becomes ("" for gone), the test that has to notice.
# "#" becomes the number of the break.
BREAKS = [
    # Topics
    (TOPICS, "model.samples(of: topic)", "(model.words.topics[topic] ?? [])", WALK + "testATopicShowsThreeWordsOnFree"),
    (TOPICS, "model.promise(of: topic)", "model.news(of: topic)", WALK + "testATopicShowsThreeWordsOnFree"),
    (TOPICS, "word.meaning", "word.example", WALK + "testATopicShowsThreeWordsOnFree"),
    (TOPICS, ".onDisappear(perform: save)", ".onDisappear(perform: Broken.on(#) ? {} : save)", BUY + "testTopicsAreKeptHoweverSomebodyLeaves"),
    (TOPICS, "new != .active", "false", BUY + "testTopicsAreKeptHoweverSomebodyLeaves"),
    (TOPICS, "model.choose(topics: picked)", "", BUY + "testTopicsAreKeptHoweverSomebodyLeaves"),
    (TOPICS, "if model.isPlus {\n                Button", "if !Broken.on(#) == model.isPlus {\n                Button", WALK + "testPlusAndTopicsOnceTheyArePaidFor"),
    (TOPICS, "model.sawNewTopic()", "", WALK + "testNoticesOverTheWord"),
    (TOPICS, "{ save(); dismiss() }", "{ if Broken.on(#) { picked = nil } else { save() }; dismiss() }", BUY + "testTopicsAreKeptHoweverSomebodyLeaves"),
    (TOPICS, "model.isPlus && on.contains(topic)", "on.contains(topic)", WALK + "testATopicShowsThreeWordsOnFree"),
    (TOPICS, "model.isPlus && on.contains(topic)", "model.isPlus && !on.contains(topic)", WALK + "testPlusAndTopicsOnceTheyArePaidFor"),
    (TOPICS, "on.symmetricDifference([topic])", "on.union([topic])", WALK + "testPlusAndTopicsOnceTheyArePaidFor"),
    (TOPICS, "if model.isPlus { picked =", "if model.isPlus || Broken.on(#) { picked =", WALK + "testATopicShowsThreeWordsOnFree"),
    (TOPICS, "model.topicsNote(picked: on)", "model.topicsNote(picked: model.topics)", WALK + "testPlusAndTopicsOnceTheyArePaidFor"),
    (TOPICS, "model.tileLabel(topic)", "\"\\(topic.name)\"", WALK + "testATopicShowsThreeWordsOnFree"),
    # Settings
    (SETTINGS, "message = await model.purchases.restore().restoreAnswer", "let found = await model.purchases.restore()\n            message = Broken.on(#) && found.end != nil ? \"Plus is on.\" : found.restoreAnswer", BUY + "testRestoreSaysWhatItFound"),
    (SETTINGS, "            isRestoring = false\n", "            if !Broken.on(#) { isRestoring = false }\n", BUY + "testRestoreSaysWhatItFound"),
    (SETTINGS, "model.aboutHeading", "\"\\(model.words.levels.values.joined().count.formatted()) real words,\\neach one checked\"", WALK + "testAboutTheWordsCountsAllOfThem"),
    (SETTINGS, "\"\\(model.level.name)\"", "\"\\(Level.sharp.name)\"", WALK + "testSkippingThroughSetup"),
    (SETTINGS, "model.topicsValue", "\"\\(3) on\"", BUY + "testTopicsAreKeptHoweverSomebodyLeaves"),
    (SETTINGS, "model.wordsADayValue", "\"\\(4.formatted())\"", WALK + "testAMonthLaterOnFree"),
    (SETTINGS, "model.favoritesValue", "nil", WALK + "testAMonthLaterOnFree"),
    (SETTINGS, "model.eveningValue", "\"On\"", WALK + "testAMonthLaterOnFree"),
    (SETTINGS, "model.plusValue()", "\"On\"", WALK + "testAMonthLaterOnFree"),
    (SETTINGS, "if model.isPlus { model.go(to: .plusStatus) }", "if Broken.on(#) != model.isPlus { model.go(to: .plusStatus) }", WALK + "testPlusAndTopicsOnceTheyArePaidFor"),
    (SETTINGS, "model.deleteWords()", "", WALK + "testPeopleCanWriteToUsAndTakeOrDeleteTheirWords"),
    (SETTINGS, "Button(\"Cancel\", role: .cancel) {}", "Button(\"Cancel\", role: .cancel) { if Broken.on(#) { model.deleteWords() } }", WALK + "testPeopleCanWriteToUsAndTakeOrDeleteTheirWords"),
    (SETTINGS, "openURL(AppInfo.feedback) { if !$0 {", "openURL(AppInfo.feedback) { if $0 != !Broken.on(#) {", WALK + "testPeopleCanWriteToUsAndTakeOrDeleteTheirWords"),
    (SETTINGS, "openURL(AppInfo.reportMistake) { if !$0 {", "openURL(AppInfo.reportMistake) { if $0 != !Broken.on(#) {", WALK + "testAboutTheWordsCountsAllOfThem"),
    (SETTINGS, "NumberDot(number: index + 1)", "NumberDot(number: index)", WALK + "testSkippingThroughSetup"),
    (SETTINGS, "if isSheet { Button", "if isSheet != Broken.on(#) { Button", WALK + "testThePricesPage"),
    # Words
    (WORDS, "if model.showsPlusEnded { ended }", "if model.showsPlusEnded != Broken.on(#) { ended }", WALK + "testNoticesOverTheWord"),
    (WORDS, "model.choose(topics: model.topics.union([topic]))", "model.choose(topics: [topic])", WALK + "testNoticesOverTheWord"),
    (WORDS, "Button(\"Not now\") { withAnimation { model.sawNewTopic() } }", "Button(\"Not now\") { withAnimation { if !Broken.on(#) { model.sawNewTopic() } } }", WALK + "testNoticesOverTheWord"),
    (WORDS, "model.dismissPlusEnded()", "", WALK + "testNoticesOverTheWord"),
    (WORDS, "model.news(of: topic)", "model.promise(of: topic)", WALK + "testNoticesOverTheWord"),
    (WORDS, "if !model.isPlus {", "if model.isPlus == Broken.on(#) {", WALK + "testAMonthLaterOnFree"),
    (WORDS, "model.pastRows()", "Array(model.pastRows().reversed())", WALK + "testAMonthLaterOnFree"),
    (WORDS, "row.when", "nil", WALK + "testAMonthLaterOnFree"),
    (WORDS, "model.go(to: .word(row.entry))", "model.go(to: .word(model.current ?? row.entry))", WALK + "testAMonthLaterOnFree"),
    (WORDS, "title: \"\\(entry.at.longDay())\"", "title: Broken.on(#) ? \"\\(Moment(Clock.now).longDay())\" : \"\\(entry.at.longDay())\"", WALK + "testATapOnAnOldWidget"),
    (WORDS, "if model.favorites.isEmpty {", "if model.favorites.isEmpty != Broken.on(#) {", WALK + "testFreeFromFirstOpen"),
    (WORDS, "Self.readingTime", ".zero", BUY + "testPricesComeUpByThemselvesOnce"),
    (WORDS, "        model.showsPaywall = true\n    }\n\n    private func askForRating", "        if !Broken.on(#) { model.showsPaywall = true }\n    }\n\n    private func askForRating", BUY + "testPricesComeUpByThemselvesOnce"),
    # Plus
    (PLUS, "price(\"Monthly\", \"a month\", .monthly)", "price(\"Monthly\", \"a year\", .monthly)", WALK + "testThePricesPage"),
    (PLUS, "let isOn = plan == item,", "let isOn = (plan == item) != Broken.on(#),", WALK + "testThePricesPage"),
    (PLUS, "{ plan = item }", "{ if !Broken.on(#) { plan = item } }", WALK + "testThePricesPage"),
    (PLUS, "shop.prices[item] ?? \"…\"", "shop.prices[.monthly] ?? \"…\"", WALK + "testThePricesPage"),
    (PLUS, "plan.button(price: shop.prices[plan])", "plan.button(price: shop.prices[.monthly])", WALK + "testThePricesPage"),
    (PLUS, "plan.terms(price: shop.shelf == .ready ? shop.prices[plan] : nil)", "PlusStatus.Plan.monthly.terms(price: shop.prices[plan])", WALK + "testThePricesPage"),
    (PLUS, "shop.buy(plan)", "shop.buy(Broken.on(#) ? .monthly : plan)", BUY + "testBuyingPlusLandsOnTopics"),
    # Without this line alone the watch on the plan often opens Topics as well, so here the purchase also stays unfinished.
    (PLUS, "if outcome == .bought { finish() }", "if outcome == .bought { if Broken.on(#) { return } else { finish() } }", BUY + "testBuyingPlusLandsOnTopics"),
    (PLUS, "if case .topic = model.path.last { model.path.removeLast() }\n        model.go(to: .topics)", "if case .topic = model.path.last { model.path.removeLast() }\n        if !Broken.on(#) { model.go(to: .topics) }", BUY + "testRestoreSaysWhatItFound"),
    (PLUS, "outcome == .notCharged", "false", BUY + "testAFailedPaymentChangesNothing"),
    (PLUS, "message = outcome.message", "", BUY + "testAskingAParentThenGettingAYes"),
    (PLUS, "if old == nil, new != nil, !isBusy { finish() }", "", BUY + "testAskingAParentThenGettingAYes"),
    (PLUS, "if status.isOn { finish() }", "if status.isOn || Broken.on(#) { finish() }", BUY + "testRestoreSaysWhatItFound"),
    (PLUS, "message = status.restoreAnswer", "message = \"Plus is on.\"", BUY + "testRestoreSaysWhatItFound"),
    (PLUS, "Button(\"Not now\") { showsNotCharged = false }", "Button(\"Not now\") { showsNotCharged = Broken.on(#) }", WALK + "testThePricesPage"),
    # Not the lock against two taps in buy(): Apple's store sells a plan once anyway, so testTwoQuickTapsPayOnce passes without it.
    (PLUS, "model.plusSentence()", "nil", WALK + "testWhatTheScreensSay"),
    (PLUS, "if model.isPlus {\n                Button(\"Change", "if model.isPlus != Broken.on(#) {\n                Button(\"Change", WALK + "testPlusAndTopicsOnceTheyArePaidFor"),
    # Setup and the evening question
    (SETUP, "picked ?? model.level", "picked ?? .familiar", WALK + "testSkippingThroughSetup"),
    (SETUP, "isOn: $0 == level,", "isOn: ($0 == level) != Broken.on(#),", WALK + "testSkippingThroughSetup"),
    (SETUP, "model.choose(level: level)", "model.choose(level: .sharp)", WALK + "testSkippingThroughSetup"),
    (SETUP, "if model.isSettingUp { model.go(to: .firstWord) }", "if model.isSettingUp || Broken.on(#) { model.go(to: .firstWord) }", WALK + "testFreeFromFirstOpen"),
    (SETUP, "Button(\"Not now\") { model.finishSetup() }", "Button(\"Not now\") { if Broken.on(#) { model.path = [] } else { model.finishSetup() } }", WALK + "testSetupCarriesOnWhereItStopped"),
    (SETUP, "place == .lock\n            ?", "(place == .lock) != Broken.on(#)\n            ?", WALK + "testSkippingThroughSetup"),
    (SETUP, "index + 1", "index", WALK + "testSkippingThroughSetup"),
    (SETUP, "if !model.isSettingUp { dismiss() }", "if !model.isSettingUp || Broken.on(#) { dismiss() }", WALK + "testSkippingThroughSetup"),
    (SETUP, "else if place == .lock { model.go", "else if place == .lock, !Broken.on(#) { model.go", WALK + "testSkippingThroughSetup"),
    (EVENING, "!showsMeaning", "false", WALK + "testEveryButtonLeadsSomewhere"),
    (EVENING, "showsMeaning.toggle()", "", WALK + "testEveryButtonLeadsSomewhere"),
    (EVENING, "showsMeaning ? \"On your", "showsMeaning != Broken.on(#) ? \"On your", WALK + "testEveryButtonLeadsSomewhere"),
    (EVENING, "WordTime.evening()", "\"9:00 PM\"", WALK + "testEveryButtonLeadsSomewhere"),
    (EVENING, "$model.asksInTheEvening", ".constant(true)", WALK + "testEveryButtonLeadsSomewhere"),
    # The app around them
    (STYLE, "model.toggleFavorite(word)", "", WALK + "testFreeFromFirstOpen"),
    (STYLE, "model.heartLabel(word)", "\"Add \\(word.text) to favorites\"", WALK + "testFreeFromFirstOpen"),
    (STYLE, "Text(word.meaning).font(.sora(24, .semibold)).tight(0.4)", "Text(word.meaning).font(.sora(24, .semibold)).tight(0.4).lineLimit(Broken.on(#) ? 1 : nil)", "DuskwordUITests/AuditTests/testEveryScreen"),
    (APP, "model.isResuming", "false", WALK + "testSetupCarriesOnWhereItStopped"),
    (APP, "model.open($0)", "", WALK + "testATapOnAnOldWidget"),
    # What is asked of Apple
    (SHOPKEEPER, "prices.count == PlusStatus.Plan.allCases.count ? .ready : .failed", ".failed", SHOP + "testBothPricesLoad"),
    (SHOPKEEPER, "case .pending: return .waiting", "case .pending: return .cancelled", BUY + "testAskingAParentThenGettingAYes"),
    (SHOPKEEPER, "                await refresh()\n                return .bought", "                if !Broken.on(#) { await refresh() }\n                return .bought", SHOP + "testYearlyTurnsOnThenEnds"),
    (APPLE, "info.willAutoRenew", "true", BUY + "testACanceledPlanSaysWhenItEnds"),
    (APPLE, "Purchase.State(rawValue: status.state.rawValue)", "nil", SHOP + "testFailedCardAtRenewal"),
    (APPLE, "else { item.isListed = false }", "else if !Broken.on(#) { item.isListed = false }", BUY + "testRestoreSaysWhatItFound"),
    (APP, ".task(id: model.purchases.status)", ".task(id: Broken.on(#) ? PlusStatus() : model.purchases.status)", BUY + "testAPlanThatRunsOutWhileTheAppIsOpen"),
    (APP, "await model.keepUp()", "", BUY + "testAPlanThatRunsOutWhileTheAppIsOpen"),
    # Every button, every list, and what depends on the time
    (TOPICS, 'Button("See Plus") { model.showsPaywall = true }.buttonStyle(PillButton())\n            }', 'Button("See Plus") { model.showsPaywall = !Broken.on(#) }.buttonStyle(PillButton())\n            }', WALK + "testATopicShowsThreeWordsOnFree"),
    (TOPICS, 'Button("See Plus") { model.showsPaywall = true }.buttonStyle(PillButton())\n        }', 'Button("See Plus") { model.showsPaywall = !Broken.on(#) }.buttonStyle(PillButton())\n        }', WALK + "testATopicShowsThreeWordsOnFree"),
    (TOPICS, "if let picked, model.isPlus {", "if let picked, model.isPlus, !(Broken.on(#) && picked.isEmpty) {", BUY + "testTopicsAreKeptHoweverSomebodyLeaves"),
    (TOPICS, "dismiss() }.buttonStyle(PillButton())", "if !Broken.on(#) { dismiss() } }.buttonStyle(PillButton())", BUY + "testTopicsAreKeptHoweverSomebodyLeaves"),
    (TOPICS, "BigWord(text: topic.name, size: 72)", "BigWord(text: Broken.on(#) ? Topic.food.name : topic.name, size: 72)", WALK + "testATopicShowsThreeWordsOnFree"),
    (TOPICS, "model.go(to: .topic(topic))", "", WALK + "testATopicShowsThreeWordsOnFree"),
    (WORDS, "model.go(to: .past)", "", WALK + "testFreeFromFirstOpen"),
    (WORDS, "model.go(to: .settings)", "", WALK + "testFreeFromFirstOpen"),
    (WORDS, "model.go(to: .favorites)", "", WALK + "testFreeFromFirstOpen"),
    (WORDS, "Text(entry.at.longDay())", "Text(Broken.frozen(#, entry.at.longDay()))", WALK + "testTheWordChangesAtMidnight"),
    (WORDS, "GlowRow(word: model.word(row.entry), note: ", "GlowRow(word: model.word(row.entry), note: Broken.on(#) ? Broken.frozen(#, \"\\(row.entry)\", row.when) : ", WALK + "testPastWordsStayRightAtMidnight"),
    (WORDS, "GlowRow(word: model.word(row.entry), note: Broken", "GlowRow(word: model.word(row.entry), note: Broken.on(#) ? Broken.frozen(#, \"\\(row.entry)\", row.when) : Broken", BUY + "testPastWordsWithPlusStayRightAtMidnight"),
    (WORDS, "model.showsPaywall = true }.buttonStyle(PillButton(kind: .lilac, height: 50))", "model.showsPaywall = !Broken.on(#) }.buttonStyle(PillButton(kind: .lilac, height: 50))", WALK + "testNoticesOverTheWord"),
    (WORDS, "model.showsPaywall = true }.buttonStyle(PillButton(height: 54))", "model.showsPaywall = !Broken.on(#) }.buttonStyle(PillButton(height: 54))", WALK + "testFreeFromFirstOpen"),
    (WORDS, ".favorite(word)", ".favorite(Broken.on(#) ? model.favorites[0] : word)", WALK + "testFavoritesKeepTheirOrder"),
    (WORDS, "ForEach(model.favorites)", "ForEach(Broken.on(#) ? model.favorites.reversed() : model.favorites)", WALK + "testFavoritesKeepTheirOrder"),
    (WORDS, "model.mayOfferPlus && phase == .active)", "model.mayOfferPlus && phase == .active || Broken.on(#))", BUY + "testPricesComeUpByThemselvesOnce"),
    (WORDS, "model.askedForRating()", "", WALK + "testTheRatingRequestAfterHearingAWord"),
    (WORDS, "        requestReview()", "        if !Broken.on(#) { requestReview() }", WALK + "testTheRatingRequestAfterHearingAWord"),
    (PLUS, "Button { dismiss() } label", "Button { if !Broken.on(#) { dismiss() } } label", WALK + "testEveryButtonLeadsSomewhere"),
    (PLUS, "showsNotCharged = false; buy() }", "showsNotCharged = false; if !Broken.on(#) { buy() } }", BUY + "testTryAgainAfterAFailedPayment"),
    (PLUS, "action: restore)", "action: { if !Broken.on(#) { restore() } })", BUY + "testRestoreSaysWhatItFound"),
    (PLUS, "showsPrivacy = true", "", WALK + "testThePricesPage"),
    (PLUS, "{ Task { await shop.loadPrices() } }", "{ if !Broken.on(#) { Task { await shop.loadPrices() } } }", BUY + "testPricesThatDontLoad"),
    (PLUS, "shop.shelf == .failed", "false", BUY + "testPricesThatDontLoad"),
    (PLUS, ".task { await shop.loadPrices() }", ".task { if !Broken.on(#) { await shop.loadPrices() } }", BUY + "testBuyingPlusLandsOnTopics"),
    (PLUS, "if case .topic = model.path.last {", "if case .topic = model.path.last, !Broken.on(#) {", BUY + "testBuyingPlusLandsOnTopics"),
    (PLUS, "        dismiss()\n    }\n}", "        if !Broken.on(#) { dismiss() }\n    }\n}", BUY + "testBuyingPlusLandsOnTopics"),
    (PLUS, 'Button("Change or cancel") { managePlan() }', 'Button("Change or cancel") { if !Broken.on(#) { managePlan() } }', BUY + "testACanceledPlanSaysWhenItEnds"),
    (PLUS, 'Button("See Plus") { model.showsPaywall = true }', 'Button("See Plus") { model.showsPaywall = !Broken.on(#) }', BUY + "testAPlanThatRunsOutWhileTheAppIsOpen"),
    (SETTINGS, "model.go(to: .level)", "", WALK + "testEveryButtonLeadsSomewhere"),
    (SETTINGS, "model.go(to: .topics)", "", WALK + "testEveryButtonLeadsSomewhere"),
    (SETTINGS, 'isLocked: !model.isPlus) { openPlus() }', 'isLocked: !model.isPlus) { if !Broken.on(#) { openPlus() } }', WALK + "testEveryButtonLeadsSomewhere"),
    (SETTINGS, "{ openPlus() }\n                    row(\"Restore", "{ if !Broken.on(#) { openPlus() } }\n                    row(\"Restore", WALK + "testEveryButtonLeadsSomewhere"),
    (SETTINGS, "model.go(to: .favorites)", "", WALK + "testFavoritesKeepTheirOrder"),
    (SETTINGS, "model.go(to: .evening)", "", WALK + "testEveryButtonLeadsSomewhere"),
    (SETTINGS, 'row("Add to Lock Screen") { model.go(to: .lockGuide) }', 'row("Add to Lock Screen") { if !Broken.on(#) { model.go(to: .lockGuide) } }', WALK + "testEveryButtonLeadsSomewhere"),
    (SETTINGS, 'Button("Show me how to add one") { model.go(to: .lockGuide) }', 'Button("Show me how to add one") { if !Broken.on(#) { model.go(to: .lockGuide) } }', WALK + "testEveryButtonLeadsSomewhere"),
    (SETTINGS, "model.go(to: .homeGuide)", "model.go(to: .lockGuide)", WALK + "testEveryButtonLeadsSomewhere"),
    (SETTINGS, "model.go(to: .help)", "", WALK + "testEveryButtonLeadsSomewhere"),
    (SETTINGS, "model.go(to: .about)", "", WALK + "testEveryButtonLeadsSomewhere"),
    (SETTINGS, "model.go(to: .privacy)", "", WALK + "testEveryButtonLeadsSomewhere"),
    (SETTINGS, "model.go(to: .licenses)", "", WALK + "testEveryButtonLeadsSomewhere"),
    (SETTINGS, "{ restore() }", "{ if !Broken.on(#) { restore() } }", BUY + "testRestoreSaysWhatItFound"),
    (SETTINGS, "openURL(AppInfo.support)", "", WALK + "testLinksOpenInSafari"),
    (SETTINGS, "isDeleting = true", "", WALK + "testPeopleCanWriteToUsAndTakeOrDeleteTheirWords"),
    (SETTINGS, "message = \"Done. Your widgets will show today’s word in a moment.\"", "", WALK + "testSkippingThroughSetup"),
    (SETTINGS, "{ dismiss() }", "{ if !Broken.on(#) { dismiss() } }", WALK + "testEveryButtonLeadsSomewhere"),
    (SETUP, "model.path = [.level]", "", WALK + "testSkippingThroughSetup"),
    (SETUP, "picked = item", "", WALK + "testSkippingThroughSetup"),
    (SETUP, "else { dismiss() }\n            }", "else if !Broken.on(#) { dismiss() }\n            }", WALK + "testFreeFromFirstOpen"),
    (SETUP, "model.go(to: .lockGuide)", "", WALK + "testSkippingThroughSetup"),
    (SETUP, "model.go(to: .homeGuide) } else { model.finishSetup() }", "model.go(to: .homeGuide) } else if !Broken.on(#) { model.finishSetup() }", WALK + "testSkippingThroughSetup"),
    (STYLE, "Speaker.shared.say(word.text)", "", WALK + "testTheRatingRequestAfterHearingAWord"),
    (STYLE, "ShareLink(item: word.shared)", "ShareLink(item: Broken.on(#) ? word.text : word.shared)", WALK + "testSharingAWord"),
    (STYLE, "Text(word.meaning)", "Text(Broken.on(#) ? word.example : word.meaning)", WALK + "testWhatTheScreensSay"),
    (STYLE, "Text(word.example)", "Text(Broken.on(#) ? word.meaning : word.example)", WALK + "testWhatTheScreensSay"),
    (FACES, 'if asks { Text("What does it mean?") } else { Text(word.meaning) } }\n                .font(.soraFixed', 'if asks != Broken.on(#) { Text("What does it mean?") } else { Text(word.meaning) } }\n                .font(.soraFixed', WALK + "testThePagesWithFacts"),
    (FACES, 'if asks { Text("What does it mean?") } else { Text(word.meaning) } }\n                .font(.system', 'if asks != Broken.on(#) { Text("What does it mean?") } else { Text(word.meaning) } }\n                .font(.system', WALK + "testThePagesWithFacts"),
    (SHOPKEEPER, "} catch {\n            return .notCharged", "} catch {\n            return Broken.on(#) ? .cancelled : .notCharged", BUY + "testAFailedPaymentChangesNothing"),
    (SHOPKEEPER, "        status = answer", "        if !Broken.on(#) { status = answer }", SHOP + "testYearlyTurnsOnThenEnds"),
    (SHOPKEEPER, "products[plan]?.displayPrice", "products[.monthly]?.displayPrice", SHOP + "testBothPricesLoad"),
    (APPLE, "info.autoRenewPreference", "\"\"", SHOP + "testYearlyToMonthlyWaitsForTheRenewal"),
    (APPLE, "latest.expirationDate", "nil", BUY + "testBuyingPlusLandsOnTopics"),
    (SHOPKEEPER, "for _ in 0..<3 {", "for _ in 0..<(Broken.on(#) ? 0 : 3) {", SHOP + "testAPurchaseThatIsConfirmedLate"),
    (SHOPKEEPER, "return .unconfirmed", "return Broken.on(#) ? .bought : .unconfirmed", SHOP + "testAPurchaseThatIsNeverConfirmed"),
    # What was planted in round 4, and its neighbors
    (PLUS, "else { Text(subscribe) }", "else { Text(plan.button(price: shop.prices[Broken.on(#) ? .monthly : plan])) }", WALK + "testThePricesPage"),
    (MODEL, 'store.defaults.set(false, forKey: "plusEndedNotice")', 'if !Broken.on(#) { store.defaults.set(false, forKey: "plusEndedNotice") }', BUY + "testAPlanThatRunsOutWhileTheAppIsOpen"),
    (MODEL, "if !isPretending { store.defaults.set(seenTopic", "if !isPretending, !Broken.on(#) { store.defaults.set(seenTopic", BUY + "testTheNewTopicIsAnnouncedUntilSomebodyAnswers"),
    (TIMELINE, "days: WordTime.daysAhead", "days: Broken.on(#) ? 0 : WordTime.daysAhead", LOOK + "testTheWidgetHasTwoWeeksReady"),
    (TIMELINE, "WordTime.nextLook(after: now)", "Broken.on(#) ? now.addingTimeInterval(14 * 86_400) : WordTime.nextLook(after: now)", LOOK + "testTheWidgetHasTwoWeeksReady"),
    (TIMELINE, "case .systemSmall: .small", "case .systemSmall: Broken.on(#) ? .medium : .small", LOOK + "testEverySizeGetsItsOwnFace"),
    (TIMELINE, "        asks ? ", "        asks && !Broken.on(#) ? ", LOOK + "testEverySizeGetsItsOwnFace"),
    # The label is right and the drawn text is wrong
    (SETUP, "Text(item.about)", "Text(Broken.on(#) ? Level.sharp.about : item.about)", WALK + "testWhatIsDrawn"),
    (TOPICS, "Text(topic.name).font(.sora(23", "Text(Broken.on(#) ? Topic.food.name : topic.name).font(.sora(23", WALK + "testWhatIsDrawn"),
    # Apple's page that doesn't come, and the sound
    (PLUS, "timeIntervalSince(askedForPage) > 3 {", "timeIntervalSince(askedForPage) > 3, !Broken.on(#) {", WALK + "testApplesPageThatDoesNotCome"),
    (PLUS, "} catch {\n                openURL(AppInfo.plans)", "} catch {\n                if !Broken.on(#) { openURL(AppInfo.plans) }", WALK + "testApplesPageThatDoesNotCome"),
    ("Sources/App/Speaker.swift", "guard tap == asked.withLock({ $0 }) else { return }\n            // A tap", "guard tap == asked.withLock({ $0 }) || Broken.on(#) else { return }\n            // A tap", "DuskwordTests/SpeakerTests/testOnlyTheLastWordAskedForIsSaid"),
]
SWITCH = """
/// Put in by ci/breaks.py on the Mac that tests the tests. Never in the app that people get.
enum Broken {
    static func on(_ number: Int) -> Bool { ProcessInfo.processInfo.environment["BREAK"] == "\\(number)" }
    /// What stood there first, and never anything newer.
    static func frozen<Value>(_ number: Int, _ value: Value) -> Value { frozen(number, "", value) }
    static func frozen<Value>(_ number: Int, _ key: String, _ value: Value) -> Value {
        guard on(number) else { return value }
        if let old = first[key] as? Value { return old }
        first[key] = value
        return value
    }
    nonisolated(unsafe) private static var first: [String: Any] = [:]
}
"""


def write():
    codes = {file: Path(file).read_text(encoding="utf-8") for file, *_ in BREAKS}
    stale = []
    for number, (file, old, new, _) in enumerate(BREAKS, 1):
        if codes[file].count(old) != 1:
            stale.append(f"STALE {number}: {codes[file].count(old)} times in {file}: {old}")
            continue
        if "#" in new:
            new = new.replace("#", str(number))
        elif not new:
            new = f"if !Broken.on({number}) {{ {old} }}"
        elif old.startswith(("price(", "message = ", "model.choose", "model.go")):
            new = f"if Broken.on({number}) {{ {new} }} else {{ {old} }}"
        elif old.startswith("case "):
            new = f"{old.split('return')[0]}return Broken.on({number}) ? {new.split('return ')[1]} : {old.split('return ')[1]}"
        else:
            new = f"(Broken.on({number}) ? {new} : {old})"
        codes[file] = codes[file].replace(old, new)
    if stale:
        sys.exit("\n".join(stale))
    for file, code in codes.items():
        Path(file).write_text(code, encoding="utf-8")
    with open("Sources/Shared/AppInfo.swift", "a", encoding="utf-8") as file:
        file.write(SWITCH)


def xcodebuild(log, *arguments, **more):
    with open(log, "w") as file:
        return subprocess.run(["xcodebuild", *arguments, "-project", "Duskword.xcodeproj", "-scheme", "Duskword", "-derivedDataPath", "broken"], stdout=file, stderr=subprocess.STDOUT, env={**os.environ, **more}).returncode == 0


def errors(log):
    return [line.split("error: ")[1] for line in Path(log).read_text(errors="replace").splitlines() if ".swift:" in line and "error: " in line]


def numbers(asked):
    """"90,100-109" is break 90 and breaks 100 to 109."""
    for part in asked.split(","):
        first, _, last = part.partition("-")
        yield from range(int(first), int(last or first) + 1)


# The simulator stumbled. That says nothing about the break.
STUMBLES = ("does not have a process ID", "Failed to terminate", "Failed to launch")


def main():
    if len(sys.argv) < 2 or sys.argv[1].startswith("-") and sys.argv[1] != "--write":
        sys.exit("breaks.py --write, or breaks.py <simulator> [numbers]. Both change Sources: put them back with git restore Sources")
    write()
    if sys.argv[1] == "--write":
        return
    if not xcodebuild("results/breaks-build.log", "build-for-testing", "-destination", "generic/platform=iOS Simulator", "CODE_SIGN_IDENTITY=-", "CODE_SIGNING_REQUIRED=NO", "COMPILER_INDEX_STORE_ENABLE=NO"):
        sys.exit("NO BUILD\n" + "\n".join(sorted(set(errors("results/breaks-build.log")))))
    said = []
    for number in numbers(sys.argv[2] if len(sys.argv) > 2 else f"1-{len(BREAKS)}"):
        file, old, new, test = BREAKS[number - 1]
        log = f"results/break-{number}.log"
        for _ in range(3):
            passed = xcodebuild(log, "test-without-building", "-destination", f"id={sys.argv[1]}", "-parallel-testing-enabled", "NO", "-test-timeouts-enabled", "YES",
                                "-default-test-execution-time-allowance", "300", "-maximum-test-execution-time-allowance", "300", f"-only-testing:{test}", TEST_RUNNER_BREAK=str(number))
            found = [error for error in errors(log) if not any(stumble in error for stumble in STUMBLES)]
            if passed or found:
                break
        said.append(f"{'MISSED ' if passed else 'NOTICED' if found else 'NO TEST'} {number} {Path(file).stem}: {' '.join(old.split())[:90]} | {found[0][:200] if found else ''}")
        print(said[-1], flush=True)
        Path("results/breaks.txt").write_text("\n".join(said) + "\n", encoding="utf-8")
    sys.exit(any(not line.startswith("NOTICED") for line in said))


main()
