#!/bin/bash
# Everything the robots check, on one Mac: `bash ci/mac.sh 26` or `bash ci/mac.sh 27`.
# The second line of ci/mac-run.txt picks the steps ("all" for every one but "arabic" and "lock"), the third, if there is one, single tests,
# and the fourth which of the breaks on which Mac, such as "26:46-87 27:1-45".
set -uo pipefail
PART=$1 # "26", or "26-b" for a second job on the same kind of Mac
MAC=${PART%%-*}
STEPS=$(sed -n 2p ci/mac-run.txt)
ONLY=$(sed -n 3p ci/mac-run.txt)
# "26: <tests> 27: <tests>" gives each Mac its own.
case "$ONLY" in [0-9]*) ONLY=$(tr ' ' '\n' <<< "$ONLY" | awk -v mac="$MAC:" '/^[0-9]+:$/ { mine = $0 == mac; next } mine' | xargs) ;; esac
FAILED=()
APP=build/Build/Products/Debug-iphonesimulator/Duskword.app
SCREENS="welcome level first lock home today ended past pastPlus favorites noFavorites settings settingsPlus topics topicsOn topic plus plusYearly failed plusStatus switching paymentFailed newTopic help about privacy licenses faces evening facesEvening"
WALKS="WalkthroughTests/testFreeFromFirstOpen WalkthroughTests/testEveryButtonLeadsSomewhere WalkthroughTests/testSetupCarriesOnWhereItStopped"
mkdir -p results/pictures

# A step can be for one job only, such as "tests@26" or "small@26-b".
named() { [[ " $STEPS " == *" $1 "* || " $STEPS " == *" $1@$PART "* ]]; }
wants() { [[ " $STEPS " == *" all "* ]] || named "$1"; }

# phone <short name> <device> <iOS, such as 26-2>: makes a simulator, starts it and leaves its id in $ID.
phone() {
  ID=$(xcrun simctl create "$1" "$2" "com.apple.CoreSimulator.SimRuntime.iOS-$3") || { FAILED+=("no $2 on iOS $3"); return 1; }
  xcrun simctl boot "$ID" && xcrun simctl bootstatus "$ID" -b > /dev/null
  xcrun simctl status_bar "$ID" override --time 9:41 --batteryState discharging --batteryLevel 100 --dataNetwork wifi --wifiBars 3 --cellularMode active --cellularBars 4 > /dev/null 2>&1
  echo "== $1: $2, iOS $3"
}

# picture <name>: waits until the screen stands still. A slow Mac may still show the plain opening screen, which makes a small file.
picture() {
  local file="results/pictures/$1.png" before= now=
  for _ in $(seq 20); do
    xcrun simctl io "$ID" screenshot --type=png "$file" 2>> results/pictures.log || { FAILED+=("picture $1"); return; }
    now=$(md5 -q "$file")
    [ "$now" = "$before" ] && [ "$(stat -f %z "$file")" -gt 150000 ] && return
    before=$now; sleep 1
  done
  FAILED+=("picture $1 never stood still")
}

# shoot <name in front of the pictures> <screens...>
shoot() {
  local front=$1; shift
  xcrun simctl install "$ID" "$APP"
  for screen in "$@"; do
    xcrun simctl launch --terminate-running-process "$ID" app.duskword.daily -demo "$screen" ${LOCALE:-} > /dev/null; sleep 3
    picture "$front-$screen"
  done
  xcrun simctl terminate "$ID" app.duskword.daily 2> /dev/null
}

# tests <name of the log> <tests...>
tests() {
  local name=$1; shift
  local args=(); for t in "$@"; do args+=("-only-testing:$t"); done
  # Apple's pretend store sometimes holds a purchase back, or hands over one from the test before. Those tests get a second try,
  # and every test that needed one is listed. A real fault fails twice.
  # So do the tests on the iPhone Duo, whose simulator sometimes can't close the app.
  case "$name $*" in duo*|*BuyingTests*|*PurchaseTests*) args+=(-retry-tests-on-failure -test-iterations 2 -test-repetition-relaunch-enabled YES) ;; esac
  watch_for_hangs "$name" & local watch=$!
  xcodebuild test-without-building -project Duskword.xcodeproj -scheme Duskword -destination "id=$ID" -derivedDataPath "${BUILD:-build}" -parallel-testing-enabled NO \
    -test-timeouts-enabled YES -default-test-execution-time-allowance ${ALLOW:-1200} -maximum-test-execution-time-allowance ${ALLOW:-1200} \
    "${args[@]}" -resultBundlePath "$name.xcresult" > "results/$name.log" 2>&1 || FAILED+=("tests $name")
  kill $watch
  grep -E "error:|Test Case.*(passed|failed|skipped)|^AUDIT|^TIMED" "results/$name.log"
  sed -n "s/.*Test Case '-\\[\\(.*\\)\\]' failed.*/NEEDED A SECOND TRY OR FAILED: \\1/p" "results/$name.log" | sort | uniq -c | tee "results/$name-tries.txt"
  xcrun xcresulttool export attachments --path "$name.xcresult" --output-path "results/$name-pictures" > /dev/null 2>&1
  # GitHub takes no file over 100 MB, and one of them would cost all the results.
  find "results/$name-pictures" -name "*.mp4" | while read -r film; do
    avconvert -p Preset640x480 -s "$film" -o "${film%.mp4}-small.m4v" < /dev/null > /dev/null 2>&1; rm "$film"
  done
  find results -size +40M -delete
}

# Looks at the app every 5 seconds. When it keeps the processor busy for half a minute, this writes down what it is doing.
watch_for_hangs() {
  local busy=0 found=0 id= load=
  while sleep 5; do
    read -r id load < <(ps -axo pid=,pcpu=,command= | grep '/Duskword.app/Duskword' | grep -v grep | awk '{ print $1, int($2) }' | head -1)
    if [ -n "$id" ] && [ "${load:-0}" -gt 85 ]; then busy=$((busy + 1)); else busy=0; fi
    if [ $busy = 6 ] && [ $found -lt 5 ]; then
      found=$((found + 1)); echo "$(date +%T) $1: busy for 30 seconds" >> results/hangs.txt
      sample "$id" 2 -file "results/hang-$1-$found.txt" > /dev/null 2>&1
    fi
  done
}

done_with() { xcrun simctl shutdown "$ID" > /dev/null 2>&1; }

if [ "$STEPS" != arabic ]; then
xcodebuild build-for-testing -project Duskword.xcodeproj -scheme Duskword -destination "generic/platform=iOS Simulator" -derivedDataPath build \
  CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO COMPILER_INDEX_STORE_ENABLE=NO > results/build.log 2>&1
BUILT=$?
grep -E "error:|warning: .*(Sources|Tests)|\*\*" results/build.log | sort -u | head -60
[ $BUILT -eq 0 ] || exit 1
fi

if [ "$MAC" = 26 ]; then NOW=26-2; else NOW=27-2; fi

if wants tests && phone main "iPhone 17" $NOW; then
  if [ -n "$ONLY" ]; then tests main $ONLY
  elif [ "$MAC" = 26 ]; then tests main DuskwordTests DuskwordUITests/WalkthroughTests DuskwordUITests/AuditTests
  else
    tests main DuskwordTests/SpeakerTests DuskwordTests/DiaryTests DuskwordTests/LastingTests DuskwordTests/ModelTests DuskwordTests/WidgetLookTests DuskwordUITests/WalkthroughTests DuskwordUITests/AuditTests
  fi
  done_with
fi

# Apple's pretend store hangs inside the app on iOS 27.2 (December 25, 2026), so PurchaseTests run on the 26 Mac only.
# Buying on the screen, as a person does, works on both.
if wants shop && phone shop "iPhone 17" $NOW; then ALLOW=400 tests shop DuskwordUITests/BuyingTests; done_with; fi

# The app's own screens for the App Store pictures, at the size Apple asks for.
if [ "$MAC" = 27 ] && wants store && phone store "iPhone 17" $NOW; then
  sleep 90 # a new iPhone shows notices of its own at first
  shoot store today pastPlus level topicsOn
  # The large widget on the Home Screen, by day and in the evening, without the test's own icon beside it.
  tests large DuskwordUITests/WalkthroughTests/testLargeWidgetForTheStore
  xcrun simctl uninstall "$ID" app.duskword.DuskwordUITests.xctrunner
  for time in day night; do
    [ $time = night ] && xcrun simctl status_bar "$ID" override --time 8:30
    xcrun simctl launch --terminate-running-process "$ID" app.duskword.daily -pictureTime $time > /dev/null; sleep 6
    xcrun simctl terminate "$ID" app.duskword.daily; sleep 8
    xcrun simctl io "$ID" screenshot --type=png "results/pictures/store-widget-$time.png" 2> /dev/null || FAILED+=("picture of the widget by $time")
  done
  done_with
fi

if [ "$MAC" = 26 ]; then
  if wants old && phone old "iPhone 16" 18-6; then
    tests old $(for w in $WALKS; do echo "DuskwordUITests/$w"; done)
    shoot old today plus topics; done_with
  fi
  if wants small && phone small "iPhone SE (3rd generation)" 26-2; then
    shoot small $SCREENS
    xcrun simctl ui "$ID" content_size accessibility-extra-extra-extra-large
    shoot large $SCREENS
    xcrun simctl ui "$ID" content_size large
    xcrun simctl spawn "$ID" defaults write com.apple.Accessibility EnhancedTextLegibilityEnabled -bool true
    shoot bold today plus settings
    xcrun simctl spawn "$ID" defaults write com.apple.Accessibility EnhancedTextLegibilityEnabled -bool false
    LOCALE="-AppleLocale de_DE -AppleICUForce24HourTime YES" shoot german today pastPlus plusStatus settingsPlus
    LOCALE="-AppleLocale th_TH@calendar=buddhist" shoot buddhist today pastPlus plusStatus settingsPlus
    done_with
  fi
else
  if wants big && phone big "iPhone 18 Pro Max" $NOW; then shoot big $SCREENS; done_with; fi
  # Pictures from outside fail on the iPhone Duo, which comes with iOS 27.1, so a test takes them.
  if wants duo && phone duo "iPhone Duo" 27-1; then
    if [ -n "$ONLY" ]; then tests duo $ONLY
    else
      tests duo $(for w in $WALKS; do echo "DuskwordUITests/$w"; done)
      TEST_RUNNER_PICTURES=1 tests duo-screens DuskwordUITests/AuditTests/testPicturesOfEveryScreen
    fi
    done_with
  fi
  if wants pad && phone pad "iPad (A16)" $NOW; then
    tests pad $(for w in $WALKS; do echo "DuskwordUITests/$w"; done)
    shoot pad welcome today plus topics settings; done_with
  fi
  if wants taps && phone taps "iPhone 17" $NOW; then
    ( while sleep 15; do echo "$(date +%T) $(ps -axo rss=,command= | grep '/Duskword.app/Duskword' | grep -v grep | awk '{print int($1/1024) " MB"}' | head -1)"; done > results/memory.log ) & WATCH=$!
    tests taps DuskwordUITests/RandomTaps
    kill $WATCH; done_with
  fi
  if named lock && phone lock "iPhone 17" $NOW; then tests lock DuskwordUITests/WalkthroughTests/testWidgetOnTheLockScreen; done_with; fi
  if wants release; then
    # What customers get, unsigned. The screens made for tests must not be in it.
    xcodebuild build -project Duskword.xcodeproj -scheme Duskword -configuration Release -destination "generic/platform=iOS" -derivedDataPath release \
      CODE_SIGNING_ALLOWED=NO COMPILER_INDEX_STORE_ENABLE=NO > results/release.log 2>&1 || FAILED+=("release build")
    MADE=release/Build/Products/Release-iphoneos/Duskword.app
    for leftover in planPageStays planPageFails topicsOn settingsPlus plusYearly daysAhead secondsToMidnight topicOfTheMonth pictureTime; do
      if strings -a "$MADE/Duskword" | grep -q "$leftover"; then FAILED+=("test leftovers in the release: $leftover"); fi
    done
    # Version 1 is English only.
    find "$MADE" \( -name "ar.lproj" -o -name "meanings-*" -o -name "ReadexPro*" \) | grep -q . && FAILED+=("another language in the release")
    find "$MADE" -type f | sed "s#$MADE/##" | sort > results/release-files.txt
    { strings -a "$MADE/Duskword"; strings -a "$MADE/PlugIns/DuskwordWidget.appex/DuskwordWidget"; } | grep -oE "(https?|mailto):[^ \"]+" | sort -u > results/release-links.txt
    while read -r link; do
      [[ $link == http* ]] && echo "$(curl -sL -o /dev/null -m 30 -w '%{http_code}' "$link") $link"
    done < results/release-links.txt | tee results/links-checked.txt
  fi
fi

# Do the tests notice? Breaks one line at a time and expects a test to fail. Only when asked for by name.
if named breaks && phone breaks "iPhone 17" $NOW; then
  python3 ci/breaks.py "$ID" $(sed -n 4p ci/mac-run.txt | grep -oE "$MAC:[0-9,-]+" | cut -d: -f2) || FAILED+=("a broken line that no test noticed")
  git checkout -q Sources
  done_with
fi

# Only when asked for by name: the version with other languages in it, which is not the one that goes out first. Last, because it changes the project.
if named arabic; then
  python3 scripts/languages.py --write && xcodegen generate --quiet --spec project-languages.yml || FAILED+=("languages")
  export BUILD=arabic TEST_RUNNER_ARABIC=1
  APP=arabic/Build/Products/Debug-iphonesimulator/Duskword.app
  xcodebuild build-for-testing -project Duskword.xcodeproj -scheme Duskword -destination "generic/platform=iOS Simulator" -derivedDataPath arabic \
    CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO COMPILER_INDEX_STORE_ENABLE=NO > results/arabic-build.log 2>&1 || FAILED+=("build with languages")
  grep -E "error:|\*\*" results/arabic-build.log | sort -u | head -40
  UI=DuskwordUITests/ArabicTests
  IN_ARABIC="-AppleLanguages (ar) -AppleLocale ar_SA"
  MAIN="welcome level lock today pastPlus settingsPlus topicsOn plus plusStatus evening about help"
  if [ "$MAC" = 26 ]; then
    if phone arabic "iPhone 17" 26-2; then
      tests arabic DuskwordTests/ArabicTests $UI/testEveryScreenInSaudiArabia $UI/testMainScreensInTheEmirates $UI/testBuyingPlus
      # A widget speaks the iPhone's language, not the app's.
      xcrun simctl spawn "$ID" defaults write .GlobalPreferences AppleLanguages -array ar-SA en
      xcrun simctl spawn "$ID" defaults write .GlobalPreferences AppleLocale ar_SA
      xcrun simctl shutdown "$ID"; xcrun simctl boot "$ID"; xcrun simctl bootstatus "$ID" -b > /dev/null; sleep 60
      tests arabic-widget $UI/testWidgetOnTheHomeScreen $UI/testWidgetAsksInTheEvening
      done_with
    fi
    if phone arabic-small "iPhone SE (3rd generation)" 26-2; then
      tests arabic-small $UI/testEveryScreenInSaudiArabia
      xcrun simctl ui "$ID" content_size accessibility-extra-extra-extra-large
      LOCALE=$IN_ARABIC shoot arabic-large $MAIN
      done_with
    fi
    if phone arabic-old "iPhone 16" 18-6; then LOCALE=$IN_ARABIC shoot arabic-old today plus topics faces; done_with; fi
  elif phone arabic-big "iPhone 18 Pro Max" $NOW; then
    tests arabic-big $UI/testEveryScreenInSaudiArabia
    LOCALE="-AppleLanguages (ar) -AppleLocale ar_SA@calendar=islamic-umalqura" shoot arabic-islamic today pastPlus plusStatus settingsPlus
    done_with
  fi
fi

printf '%s\n' "${FAILED[@]+"${FAILED[@]}"}" | tee results/failed.txt
[ ${#FAILED[@]} -eq 0 ]
