#!/usr/bin/env bash
# Boot the app on the emulator and capture store screenshots.
# APKPure rejects images whose long side is more than twice the short side,
# so we keep the device at a phone ratio and never capture above 2:1.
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

# Work off whatever screen the AVD actually has.
SIZE=$(adb shell wm size | tr -d '\r' | awk -F': ' '{print $2}')
W=${SIZE%x*}
H=${SIZE#*x}
echo "screen ${W}x${H}"
shot() { adb exec-out screencap -p > "shots/$1.png"; echo "captured $1 ${W}x${H}"; }

adb shell am start -n $PKG/.MainActivity
sleep 15
shot 00-launch

# Onboarding: the primary button sits near the bottom of the screen.
for i in 1 2 3 4 5 6 7 8; do
  adb shell input tap $(( W / 2 )) $(( H - 170 ))
  sleep 3
  adb shell input tap $(( W / 2 )) $(( H - 330 ))
  sleep 2
  shot "0$i-step"
done

# Bottom navigation: four tabs across the width.
for i in 1 2 3 4; do
  x=$(( W * (2*i-1) / 8 ))
  adb shell input tap $x $(( H - 90 ))
  sleep 3
  shot "1$i-tab-$i"
done

adb shell input swipe $(( W / 2 )) $(( H - 500 )) $(( W / 2 )) $(( H / 3 )) 250
sleep 2
shot 20-scrolled
echo "done"
