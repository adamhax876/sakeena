#!/usr/bin/env bash
# Boot the app on the emulator and capture store screenshots at 1080x2160
# (APKPure rejects anything taller than twice its width).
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

# The default AVD boots at 320x640; make it a real phone screen.
adb shell wm size 1080x2160
adb shell wm density 440
sleep 3

adb shell am start -n $PKG/.MainActivity
sleep 15

shot() { adb exec-out screencap -p > "shots/$1.png"; echo "captured $1"; }

shot 00-launch

# Walk the onboarding: scroll down, tap the primary button, repeat.
for i in 1 2 3 4 5 6; do
  adb shell input swipe 540 1700 540 900 250
  sleep 1
  adb shell input tap 540 2050
  sleep 4
  shot "0$i-step"
done

# Bottom navigation: four tabs across the width.
for i in 1 2 3 4; do
  x=$(( 135 * (2*i-1) ))
  adb shell input tap $x 2050
  sleep 3
  shot "1$i-tab-$i"
done

# A couple of deeper screens, reached by scrolling on the last tab.
adb shell input swipe 540 1700 540 900 250
sleep 2
shot 20-scrolled
adb shell input swipe 540 1700 540 900 250
sleep 2
shot 21-scrolled-more
echo "done"
