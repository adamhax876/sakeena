#!/usr/bin/env bash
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
sleep 18
snap() { adb exec-out screencap -p > "$O/$1.png" 2>/dev/null; }
snap 00_launch
for y in 1550 1500 1600; do
  adb shell input tap 390 $y
  sleep 6
  snap cont_$y
  if ! cmp -s "$O/00_launch.png" "$O/cont_$y.png"; then echo "shots: CONTINUE_AT=$y"; break; fi
done
sleep 4
adb shell input tap 640 1002
sleep 5
snap 01_home
for y in 1500 1470 1530 1440 1560; do
  adb shell input tap 390 $y
  sleep 7
  snap tap_$y
  if ! cmp -s "$O/01_home.png" "$O/tap_$y.png"; then echo "shots: CHANGED_AT=$y"; break; fi
done
sleep 2
snap 02_target
adb shell input keyevent KEYCODE_BACK
sleep 3
snap 03_after_back
ls -la $O
