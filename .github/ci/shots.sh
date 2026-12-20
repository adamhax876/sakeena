#!/usr/bin/env bash
P=com.sakeena.sakeena
O=smoke-out/shots
mkdir -p $O
APK=$(ls app-*x86_64*debug.apk 2>/dev/null | head -1)
echo "shots: APK=$APK"
adb root >/dev/null 2>&1; sleep 2; adb wait-for-device
adb shell wm size 780x1688
adb shell wm density 320
adb shell settings put global auto_time 0
adb shell settings put global auto_time_zone 0
adb shell su 0 setprop persist.sys.timezone Africa/Cairo
adb shell setprop persist.sys.timezone Africa/Cairo
adb shell "am broadcast -a android.intent.action.TIMEZONE_CHANGED" >/dev/null 2>&1
adb shell "am broadcast -a android.intent.action.TIME_SET" >/dev/null 2>&1
adb emu geo fix 33.8116 27.2579
sleep 3
echo "shots: tz=$(adb shell getprop persist.sys.timezone | tr -d '\r') date=$(adb shell date | tr -d '\r')"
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
sleep 6
snap 01_home
echo "shots: home date=$(adb shell date | tr -d '\r')"
adb shell input tap 390 1500
sleep 7
snap 02_target
adb shell input keyevent KEYCODE_BACK
sleep 4
snap 03_home_again
ls -la $O
