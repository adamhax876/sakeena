#!/usr/bin/env bash
set -x
mkdir -p shots
adb shell wm size 780x1688
adb shell wm density 320
sleep 2
APK=$(ls build/app/outputs/flutter-apk/app-x86_64-release.apk 2>/dev/null || true)
[ -z "$APK" ] && APK=$(ls build/app/outputs/flutter-apk/*x86_64*release*.apk 2>/dev/null | head -1)
[ -z "$APK" ] && APK=$(ls build/app/outputs/flutter-apk/app-release.apk 2>/dev/null | head -1)
echo "APK=$APK"
adb install -r -t "$APK"
adb shell pm grant com.sakeena.sakeena android.permission.ACCESS_FINE_LOCATION || true
adb shell pm grant com.sakeena.sakeena android.permission.ACCESS_COARSE_LOCATION || true
adb shell pm grant com.sakeena.sakeena android.permission.POST_NOTIFICATIONS || true
adb shell am force-stop com.sakeena.sakeena
adb shell am start -n com.sakeena.sakeena/.MainActivity
sleep 25
adb exec-out screencap -p > shots/00_home.png
adb shell dumpsys window | grep -i mCurrentFocus || true
for y in 1000 1080 1160 920 1240 860; do
  adb shell input tap 390 $y
  sleep 5
  adb exec-out screencap -p > shots/tap_$y.png
  if ! cmp -s shots/00_home.png shots/tap_$y.png; then echo "CHANGED_AT=$y"; break; fi
  adb shell input keyevent KEYCODE_BACK || true
  sleep 2
done
ls -la shots
