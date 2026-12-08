#!/usr/bin/env bash
# One API level of the on-emulator checks: the eight device checks, then the
# tasbih kill-and-relaunch pass.
#
# Everything here runs on one emulator inside android-emulator-runner, so it is
# a single script rather than several workflow steps: each step would get a
# fresh shell, and the emulator only lives for the length of one script.
#
# Exit codes collected along the way:
#   a  the eight device checks
#   b  the tasbih write phase (real taps on the real screen)
#   c  the tasbih verify phase (fresh process reads the saved count)
#   d  the counts were on disk after the kill and the app came back up

set -u

API="${1:?pass the emulator API level as the first argument}"
PKG=com.sakeena.sakeena
APK=build/app/outputs/flutter-apk/app-debug.apk
DEV=emulator-5554
DRIVER=test_driver/integration_test.dart
TASBIH=integration_test/tasbih_persistence_test.dart

echo "===== API $API ====="

flutter build apk --debug
adb install -r "$APK"
adb shell pm grant "$PKG" android.permission.POST_NOTIFICATIONS || true
adb shell appops set "$PKG" SCHEDULE_EXACT_ALARM allow || true

echo "----- eight device checks (API $API) -----"
flutter test integration_test/sakeena_device_test.dart -d "$DEV" \
  --reporter expanded 2>&1 | tee "checks-api-$API.log"
a=${PIPESTATUS[0]}

echo "----- tasbih write phase: real taps on the real screen (API $API) -----"
timeout 15m flutter drive --driver="$DRIVER" --target="$TASBIH" -d "$DEV" \
  --dart-define=TASBIH_PHASE=write --keep-app-running \
  > "tasbih-write-api-$API.log" 2>&1
b=$?
cat "tasbih-write-api-$API.log"

echo "----- prefs on disk after the write (API $API) -----"
adb exec-out run-as "$PKG" cat shared_prefs/FlutterSharedPreferences.xml \
  > "prefs-after-write-api-$API.xml" 2>&1
cat "prefs-after-write-api-$API.xml"

echo "----- kill the app process (API $API) -----"
adb shell am force-stop "$PKG"
sleep 2
adb shell pidof "$PKG" > "pid-after-kill-api-$API.txt" 2>&1 || true
echo "pid after force-stop: [$(cat "pid-after-kill-api-$API.txt")]"

echo "----- relaunch the installed app (API $API) -----"
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
sleep 25
adb shell pidof "$PKG" > "pid-api-$API.txt" 2>&1 || true
echo "pid after relaunch: [$(cat "pid-api-$API.txt")]"

echo "----- prefs after the kill and relaunch (API $API) -----"
adb exec-out run-as "$PKG" cat shared_prefs/FlutterSharedPreferences.xml \
  > "prefs-api-$API.xml" 2>&1
cat "prefs-api-$API.xml"

echo "----- tasbih verify phase: fresh process reads the saved count (API $API) -----"
timeout 15m flutter drive --driver="$DRIVER" --target="$TASBIH" -d "$DEV" \
  --dart-define=TASBIH_PHASE=verify --keep-app-running \
  > "tasbih-verify-api-$API.log" 2>&1
c=$?
cat "tasbih-verify-api-$API.log"

grep -q 'tasbeeh_count' "prefs-api-$API.xml" &&
  grep -q 'value="7"' "prefs-api-$API.xml" &&
  [ -s "pid-api-$API.txt" ]
d=$?

echo "EXIT: checks=$a write=$b verify=$c prefs=$d"
if [ "$a$b$c$d" != "0000" ]; then
  exit 1
fi
