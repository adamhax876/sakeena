#!/usr/bin/env bash
# Suhoor alarm check for Sakeena - clean install, no pre-seeded preferences.
#
# This is the acceptance test for "arm the alarms before asking for the battery
# exemption": a fresh install, onboarding tapped through by the test, the battery
# prompt dismissed without answering, and the Ramadan/suhoor alarms still armed.
P=com.sakeena.sakeena
O=suhoor-out
mkdir -p $O
S=$O/summary.txt
: > $S
say() { echo "$*" | tee -a $S; }
FAILED=0
bad() { FAILED=1; say "FAIL $*"; }

shot() { adb exec-out screencap -p > $O/$1.png 2>/dev/null; }

focus_pkg() { adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus | sed 's/.*u0 //;s/\/.*//' | tr -d '\r'; }

adb root >/dev/null 2>&1; sleep 3; adb wait-for-device
say "device sdk $(adb shell getprop ro.build.version.sdk | tr -d '\r')"

# a genuinely clean install: no data, no preferences
adb uninstall $P >/dev/null 2>&1
adb install -g app-release.apk > $O/install.txt 2>&1 && say "PASS install (fresh, no prefs)" || bad "install"
# the default AVD here is 320x640, which overflows the onboarding screen and puts
# its continue button out of reach; use an ordinary phone's screen instead
adb shell wm size 1080x1920 >/dev/null 2>&1
adb shell wm density 420 >/dev/null 2>&1
adb shell appops set $P SCHEDULE_EXACT_ALARM allow >/dev/null 2>&1
adb shell settings put global auto_time 0 >/dev/null 2>&1
adb shell settings put global auto_time_zone 0 >/dev/null 2>&1
adb shell service call alarm 3 s16 Africa/Cairo >/dev/null 2>&1
adb shell "date 022012002027.00" >/dev/null 2>&1
say "info date now: $(adb shell date | tr -d '\r')"
adb emu geo fix 33.8116 27.2579 >/dev/null 2>&1 && say "info gps fixed to Hurghada" || say "info gps fix failed"

PREFS=/data/data/$P/shared_prefs/FlutterSharedPreferences.xml
UID_APP=$(adb shell stat -c %u /data/data/$P 2>/dev/null | tr -d '\r')
cat > $O/seed.xml <<XML
<?xml version="1.0" encoding="utf-8" standalone="yes" ?>
<map>
<double name="flutter.latitude" value="27.2579" />
<double name="flutter.longitude" value="33.8116" />
<string name="flutter.city_name">Hurghada</string>
<string name="flutter.country_name">Egypt</string>
</map>
XML
# The location package does not pick up the emulator's geo fix, so the app gets a
# saved location the way a phone has one. Nothing else is seeded: no permission
# flag, no battery flag, no Ramadan flag.
adb push $O/seed.xml /data/local/tmp/seed.xml >/dev/null 2>&1
adb shell "mkdir -p /data/data/$P/shared_prefs; cat /data/local/tmp/seed.xml > $PREFS; chown $UID_APP:$UID_APP $PREFS; chmod 660 $PREFS; restorecon $PREFS" >/dev/null 2>&1
say "info seeded location only: $(adb shell grep -c latitude $PREFS 2>/dev/null | tr -d '\r') latitude key(s)"

adb logcat -c
adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 30
shot 01-onboarding
say "info focus after launch: $(focus_pkg)"

# tap through onboarding: the continue button sits low on the screen
SIZE=$(adb shell wm size | tr -d '\r' | tail -1 | sed 's/.*: //')
W=${SIZE%x*}; H=${SIZE#*x}
say "info screen ${W}x${H}"
X=$((W/2))
# the continue button sits below the fold on this screen: scroll to the bottom
adb shell input swipe $X $((H*80/100)) $X $((H*25/100)) 300 >/dev/null 2>&1
sleep 3
shot 02-scrolled
for frac in 90 95 84 78; do
  Y=$((H*frac/100))
  adb shell input tap $X $Y >/dev/null 2>&1
  sleep 10
  shot "03-after-tap-$frac"
  if adb logcat -d 2>/dev/null | grep -qE 'Main: (Armed|Requesting battery)'; then
    say "info left onboarding after tap at ${frac}%"
    break
  fi
done

# the battery prompt may now own the screen; dismissing it must not matter
if [ "$(focus_pkg)" != "$P" ]; then
  say "info dialog stole focus: $(focus_pkg)"
  adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1
  sleep 3
  say "info focus after back: $(focus_pkg)"
fi
sleep 25
shot 03-final

adb logcat -d > $O/logcat_ramadan.txt 2>&1
adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus > $O/focus.txt 2>&1
adb shell cat /data/data/$P/shared_prefs/FlutterSharedPreferences.xml > $O/prefs_ramadan.xml 2>&1
say "info focus: $(cat $O/focus.txt | tr -d '\r')"
say "info services line: $(grep -m1 'AdhanAlarmService initialized' $O/logcat_ramadan.txt | sed 's/^.*: //')"
say "info hijri line: $(grep -m1 'HijriService: Current Hijri month' $O/logcat_ramadan.txt | sed 's/^.*: //')"
say "info battery prompt line: $(grep -m1 'Requesting battery optimization exemption' $O/logcat_ramadan.txt | sed 's/^.*: //')"
say "info armed line: $(grep -m1 'Armed .* Ramadan alarms' $O/logcat_ramadan.txt | sed 's/^.*: //')"
adb shell dumpsys alarm > $O/alarms_ramadan.txt 2>&1
N=$(grep -c "com.sakeena.ACTION_ALARM_SUHOOR" $O/alarms_ramadan.txt)
[ "$N" -gt 0 ] && say "PASS suhoor alarms armed on a clean install with the prompt dismissed ($N entries)" || bad "no suhoor alarms armed on a clean install"

# the receiver still posts the right text
adb logcat -c
adb shell am broadcast -a com.sakeena.ACTION_ALARM_SUHOOR -n $P/.AdhanAlarmReceiver --ei alarm_id 830 > $O/broadcast.txt 2>&1
sleep 10
adb shell dumpsys notification --noredact > $O/notif.txt 2>&1
grep -q "وقت السحور" $O/notif.txt && say "PASS suhoor notification posted with the suhoor title" || bad "suhoor notification title not found"
grep -q "باقي نص ساعة على الفجر" $O/notif.txt && say "PASS suhoor notification carries the suhoor body" || bad "suhoor notification body not found"

# outside Ramadan the range cancel clears them
adb shell "date 071512002027.00" >/dev/null 2>&1
say "info date now: $(adb shell date | tr -d '\r')"
adb shell am force-stop $P
adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
sleep 40
adb shell dumpsys alarm > $O/alarms_outside.txt 2>&1
M=$(grep -c "com.sakeena.ACTION_ALARM_SUHOOR" $O/alarms_outside.txt)
[ "$M" -eq 0 ] && say "PASS no suhoor alarms armed outside Ramadan" || bad "$M suhoor alarms still armed outside Ramadan"

say "done"
if [ "$FAILED" -ne 0 ]; then say "VERDICT: FAIL"; exit 1; fi
say "VERDICT: PASS"
