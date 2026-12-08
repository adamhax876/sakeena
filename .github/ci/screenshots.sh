#!/usr/bin/env bash
# Boot the app on the emulator and capture store screenshots at 1080x2400.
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
adb shell am start -n $PKG/.MainActivity
sleep 12

shot() { adb exec-out screencap -p > "shots/$1.png"; echo "captured $1"; }

shot 00-start
# The onboarding/permission screen may sit in front; tap through the visible buttons.
adb shell input tap 540 2000; sleep 4
shot 01-after-first-tap
adb shell input tap 540 2000; sleep 4
shot 02-home
# Bottom navigation: four tabs across the width.
for i in 1 2 3 4; do
  x=$(( 135 * (2*i-1) ))
  adb shell input tap $x 2300; sleep 3
  shot "1$i-tab-$i"
done
echo "done"
