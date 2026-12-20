#!/usr/bin/env bash
# Ramadan 1448 screen captures for the promo video. Runs on the CI emulator.
P=com.sakeena.sakeena
O=smoke-out/shots
mkdir -p $O
APK=$(ls app-*x86_64*debug.apk 2>/dev/null | head -1)
echo "shots: APK=$APK"
adb shell wm size 780x1688
adb shell wm density 320
sleep 2
adb install -r -g "$APK" >/dev/null 2>&1
adb shell appops set $P SCHEDULE_EXACT_ALARM allow >/dev/null 2>&1
adb shell am force-stop $P
adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 20
adb exec-out screencap -p > $O/00_home.png 2>/dev/null
adb shell dumpsys window | grep -i mCurrentFocus || true
for y in 1050 1120 980 1200 900 880 1250; do
  adb shell input tap 390 $y
  sleep 6
  adb exec-out screencap -p > $O/tap_$y.png 2>/dev/null
  if ! cmp -s $O/00_home.png $O/tap_$y.png; then echo "shots: CHANGED_AT=$y"; break; fi
done
adb exec-out screencap -p > $O/99_final.png 2>/dev/null
ls -la $O
