#!/usr/bin/env bash
# Install the x86_64 release APK and open the Ramadan guide / Laylat al-Qadr screens.
P=com.sakeena.sakeena
O=smoke-out
mkdir -p "$O"
S="$O/summary.txt"
: > "$S"
say() { echo "$*" | tee -a "$S"; }
APK=$(ls app-release.apk 2>/dev/null | head -1)
say "apk: $APK $(stat -c %s "$APK" 2>/dev/null)"
adb wait-for-device
adb shell wm size 780x1688 >/dev/null 2>&1
adb shell wm density 320 >/dev/null 2>&1
adb install -r -g "$APK" > "$O/install.txt" 2>&1 && say "PASS install" || say "FAIL install"
adb shell appops set $P SCHEDULE_EXACT_ALARM allow >/dev/null 2>&1
snap() { adb exec-out screencap -p > "$O/$1.png" 2>/dev/null; }
focus() { adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus | tr -d '\r'; }
launch() {
  adb shell am force-stop $P
  adb shell am start -W -n $P/.MainActivity > "$O/start.txt" 2>&1
  sleep 20
  say "focus: $(focus)"
}
launch
if ! focus | grep -q "$P"; then say "info: app not in front, launching once more"; adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 15; say "focus2: $(focus)"; fi
snap 01_launch
# bottom navigation (780x1688): home tab is the rightmost
adb shell input tap 702 1620
sleep 7
snap 02_home
say "focus home: $(focus)"
# the Ramadan 1448 card sits above the bottom bar
adb shell input tap 390 1500
sleep 8
snap 03_ramadan
say "focus ramadan: $(focus)"
# inside the guide: Laylat al-Qadr row sits in the lower half
adb shell input tap 390 1150
sleep 8
snap 04_qadr
say "focus qadr: $(focus)"
adb logcat -d > "$O/logcat.txt"
grep -q "FATAL EXCEPTION" "$O/logcat.txt" && say "FAIL crash in logcat" || say "PASS no crash in logcat"
ls -la "$O"
