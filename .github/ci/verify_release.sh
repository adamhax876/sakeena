#!/usr/bin/env bash
# Install the signed release APK and open the Ramadan guide / Laylat al-Qadr screens.
P=com.sakeena.sakeena
O=smoke-out
mkdir -p $O
S=$O/summary.txt
: > $S
say() { echo "$*" | tee -a $S; }
APK=$(ls app-release.apk 2>/dev/null | head -1)
say "apk: $APK $(stat -c %s "$APK" 2>/dev/null)"
adb wait-for-device
adb shell wm size 780x1688 >/dev/null 2>&1
adb shell wm density 320 >/dev/null 2>&1
adb install -r -g "$APK" > $O/install.txt 2>&1 && say "PASS install" || say "FAIL install"
adb shell appops set $P SCHEDULE_EXACT_ALARM allow >/dev/null 2>&1
adb shell am force-stop $P
adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 20
snap() { adb exec-out screencap -p > $O/$1.png 2>/dev/null; }
snap 01_launch
for y in 1550 1500 1600 1400; do
  adb shell input tap 390 $y
  sleep 5
  snap cont_$y
done
snap 02_home
dump() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb shell cat /sdcard/ui.xml > $O/$1.xml 2>/dev/null; }
dump home
say "info: home has Ramadan text: $(grep -c 'رمضان' $O/home.xml)"
tap_text() {
  needle="$1"; out="$2"
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  adb shell cat /sdcard/ui.xml > $O/$out.xml 2>/dev/null
  line=$(grep -o "text=\"[^\"]*$needle[^\"]*\"[^>]*bounds=\"\[[0-9]*,[0-9]*\]\[[0-9]*,[0-9]*\]\"" $O/$out.xml | head -1)
  if [ -z "$line" ]; then say "MISS $needle"; return 1; fi
  b=$(echo "$line" | grep -o 'bounds="\[[0-9]*,[0-9]*\]\[[0-9]*,[0-9]*\]"' | head -1)
  x1=$(echo "$b" | sed -E 's/.*\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\].*/\1/')
  y1=$(echo "$b" | sed -E 's/.*\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\].*/\2/')
  x2=$(echo "$b" | sed -E 's/.*\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\].*/\3/')
  y2=$(echo "$b" | sed -E 's/.*\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\].*/\4/')
  adb shell input tap $(( (x1+x2)/2 )) $(( (y1+y2)/2 ))
  sleep 6
  snap "$out"
  say "PASS tapped $needle at $(( (x1+x2)/2 )),$(( (y1+y2)/2 ))"
}
tap_text 'رمضان' 03_ramadan || say "FAIL ramadan entry not found on home"
tap_text 'القدر' 04_qadr || say "FAIL laylat al-qadr entry not found"
adb logcat -d > $O/logcat.txt
grep -q "FATAL EXCEPTION" $O/logcat.txt && say "FAIL crash in logcat" || say "PASS no crash in logcat"
ls -la $O
