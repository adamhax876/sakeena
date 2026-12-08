#!/usr/bin/env bash
# Capture store screenshots on the emulator. Keeps a phone-shaped screen
# (APKPure rejects images longer than twice their width) and finds the
# primary button through the accessibility tree instead of guessing pixels.
set -u
APK=build/app/outputs/flutter-apk/app-release.apk
PKG=com.sakeena.sakeena
mkdir -p shots

adb install -r "$APK"
adb shell pm grant $PKG android.permission.ACCESS_FINE_LOCATION || true
adb shell pm grant $PKG android.permission.ACCESS_COARSE_LOCATION || true
adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS || true
adb shell appops set $PKG SCHEDULE_EXACT_ALARM allow || true
adb shell settings put global window_animation_scale 0 || true
adb shell settings put global transition_animation_scale 0 || true
adb shell settings put global animator_duration_scale 0 || true

# The emulator profile sets the screen; read it, and fall back to 1080x1920.
SIZE=$(adb shell wm size | tr -d '\r' | awk -F': ' '{print $2}')
W=$(echo "$SIZE" | cut -dx -f1); H=$(echo "$SIZE" | cut -dx -f2)
case "$W" in ''|*[!0-9]*) W=1080;; esac
case "$H" in ''|*[!0-9]*) H=1920;; esac
echo "screen ${W}x${H}"
# Give the emulator a real place to compute prayer times from (Cairo).
adb emu geo fix 31.2357 30.0444 || true
shot() { adb exec-out screencap -p > "shots/$1.png"; echo "captured $1"; }

# Tap the middle of the element whose text or content description matches $1.
tap_text() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || return 1
  adb shell cat /sdcard/ui.xml 2>/dev/null > /tmp/ui.xml || return 1
  local b
  b=$(python3 - "$1" <<'PY'
import re,sys
want=sys.argv[1]
xml=open('/tmp/ui.xml',encoding='utf-8',errors='ignore').read()
best=None
for m in re.finditer(r'<node[^>]*>', xml):
    tag=m.group(0)
    if want not in tag:
        continue
    bb=re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', tag)
    if not bb:
        continue
    x1,y1,x2,y2=map(int,bb.groups())
    best=((x1+x2)//2,(y1+y2)//2)
    break
print('%d %d'%best if best else '')
PY
)
  [ -z "$b" ] && return 1
  adb shell input tap $b
  return 0
}

# The emulator boots on UTC, which would print Cairo prayer times two hours
# off. Put it on Cairo time before the app reads the clock.
adb root >/dev/null 2>&1 || true
adb shell setprop persist.sys.timezone Africa/Cairo || true
adb shell service call alarm 3 s16 Africa/Cairo >/dev/null 2>&1 || true
adb shell settings put global auto_time_zone 0 || true

adb shell am start -n $PKG/.MainActivity
sleep 15
shot 00-launch

for i in 1 2 3 4 5 6; do
  tap_text "متابعة" || tap_text "التالي" || tap_text "السماح" || adb shell input tap $(( W / 2 )) $(( H - 120 ))
  sleep 3
  # A system permission dialog may appear even though we pre-granted; accept it.
  adb shell input tap $(( W / 2 )) $(( H - 260 ))
  sleep 2
  shot "0$i-step"
done

for i in 1 2 3 4; do
  x=$(( W * (2*i-1) / 8 ))
  adb shell input tap $x $(( H - 70 ))
  case $i in
    2)
      # Tasbih: the dhikr chips scroll horizontally; drag them back to the start
      # so the row is not captured mid-scroll.
      sleep 3
      adb shell input swipe $(( W / 5 )) $(( H / 6 )) $(( W - 60 )) $(( H / 6 )) 200 || true
      sleep 2
      ;;
    3)
      # Prayer times: the first render may be the fallback city while a fix is
      # still coming. Send a Cairo fix and tap the location card to retry, then
      # let the times settle before capturing.
      adb emu geo fix 31.2357 30.0444 || true
      adb shell input tap $(( W / 2 )) $(( H * 16 / 100 ))
      sleep 14
      ;;
    *)
      sleep 3
      ;;
  esac
  shot "1$i-tab-$i"
done
adb shell input swipe $(( W / 2 )) $(( H - 400 )) $(( W / 2 )) $(( H / 3 )) 250
sleep 2
shot 20-scrolled
echo done
