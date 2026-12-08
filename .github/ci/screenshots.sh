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

# The stock AVD boots at 320x640; make it a normal phone screen first.
adb shell wm size 1080x1920
adb shell wm density 420
sleep 3
SIZE=$(adb shell wm size | tr -d '\r' | awk -F': ' '{print $2}')
W=${SIZE%x*}; H=${SIZE#*x}
echo "screen ${W}x${H}"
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
  sleep 3
  shot "1$i-tab-$i"
done
adb shell input swipe $(( W / 2 )) $(( H - 400 )) $(( W / 2 )) $(( H / 3 )) 250
sleep 2
shot 20-scrolled
echo done
