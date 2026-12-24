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
adb shell am force-stop $P
adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 25
snap() { adb exec-out screencap -p > "$O/$1.png" 2>/dev/null; }
snap 01_launch
# bottom navigation: home tab is the rightmost item
adb shell input tap 655 1505
sleep 6
snap 02_home
dumpui() {
  adb exec-out uiautomator dump /dev/tty > "$O/$1.xml" 2>/dev/null
  sed -i 's/UI hierchary dumped to.*//' "$O/$1.xml" 2>/dev/null
  grep -o '<node[^>]*>' "$O/$1.xml" > "$O/$1.nodes" 2>/dev/null
  say "info: $1 nodes $(wc -l < "$O/$1.nodes" 2>/dev/null), ramadan hits $(grep -c 'رمضان' "$O/$1.nodes" 2>/dev/null)"
}
tap_text() {
  needle="$1"; out="$2"; fallback_x="$3"; fallback_y="$4"
  line=$(grep "text=\"[^\"]*$needle" "$O/home.nodes" 2>/dev/null | head -1)
  if [ -n "$line" ]; then
    b=$(echo "$line" | grep -o 'bounds="\[[0-9]*,[0-9]*\]\[[0-9]*,[0-9]*\]"' | head -1)
    x1=$(echo "$b" | sed -E 's/.*\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\].*/\1/')
    y1=$(echo "$b" | sed -E 's/.*\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\].*/\2/')
    x2=$(echo "$b" | sed -E 's/.*\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\].*/\3/')
    y2=$(echo "$b" | sed -E 's/.*\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\].*/\4/')
    adb shell input tap $(( (x1+x2)/2 )) $(( (y1+y2)/2 ))
    say "PASS tapped $needle by text"
  else
    adb shell input tap "$fallback_x" "$fallback_y"
    say "info: no text for $needle, tapped $fallback_x,$fallback_y"
  fi
  sleep 7
  snap "$out"
}
dumpui home
tap_text 'رمضان' 03_ramadan 390 1500
dumpui ramadan
cp "$O/ramadan.nodes" "$O/home.nodes" 2>/dev/null
tap_text 'القدر' 04_qadr 390 900
adb logcat -d > "$O/logcat.txt"
grep -q "FATAL EXCEPTION" "$O/logcat.txt" && say "FAIL crash in logcat" || say "PASS no crash in logcat"
ls -la "$O"
