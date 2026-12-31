#!/usr/bin/env bash
# Suhoor alarm check for Sakeena.
# 1. Set the device into Ramadan, launch the app, and confirm it arms suhoor alarms.
# 2. Fire the suhoor receiver the way an alarm would, and confirm the notification
#    arrives with the suhoor title and body.
# 3. Set the device outside Ramadan, relaunch, and confirm the range cancel removed them.
P=com.sakeena.sakeena
O=suhoor-out
mkdir -p $O
S=$O/summary.txt
: > $S
say() { echo "$*" | tee -a $S; }

adb root >/dev/null 2>&1; sleep 3; adb wait-for-device
say "device sdk $(adb shell getprop ro.build.version.sdk | tr -d '\r')"
adb install -r -g app-release.apk > $O/install.txt 2>&1 && say "PASS install" || say "FAIL install"
adb shell appops set $P SCHEDULE_EXACT_ALARM allow >/dev/null 2>&1
adb shell cmd deviceidle whitelist +$P >/dev/null 2>&1
adb shell settings put global auto_time 0 >/dev/null 2>&1
adb shell settings put global auto_time_zone 0 >/dev/null 2>&1
adb shell service call alarm 3 s16 Africa/Cairo >/dev/null 2>&1

PREFS=/data/data/$P/shared_prefs/FlutterSharedPreferences.xml
UID_APP=$(adb shell stat -c %u /data/data/$P 2>/dev/null | tr -d '\r')

cat > $O/seed.xml <<XML
<?xml version="1.0" encoding="utf-8" standalone="yes" ?>
<map>
<double name="flutter.latitude" value="27.2579" />
<double name="flutter.longitude" value="33.8116" />
<string name="flutter.city_name">Hurghada</string>
<string name="flutter.country_name">Egypt</string>
<boolean name="flutter.permissions_granted" value="true" />
<boolean name="flutter.battery_optimization_requested" value="true" />
<boolean name="flutter.ramadan_mode" value="true" />
<boolean name="flutter.auto_ramadan_mode" value="true" />
</map>
XML

seed_prefs() {
  adb push $O/seed.xml /data/local/tmp/seed.xml >/dev/null 2>&1
  adb shell "mkdir -p /data/data/$P/shared_prefs; cat /data/local/tmp/seed.xml > $PREFS; chown $UID_APP:$UID_APP $PREFS; chmod 660 $PREFS; restorecon $PREFS" >/dev/null 2>&1
  say "info prefs: $(adb shell grep -o 'flutter.city_name">[^<]*' $PREFS | tr -d '\r')"
}

geo() {
  adb emu geo fix 33.8116 27.2579 >/dev/null 2>&1 && say "info gps fixed to Hurghada" || say "info gps fix failed"
}

set_date() {
  adb shell "date $1" >/dev/null 2>&1
  say "info date now: $(adb shell date | tr -d '\r')"
}

focus_pkg() { adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus | sed 's/.*u0 //;s/\/.*//' | tr -d '\r'; }

launch() {
  adb shell am force-stop $P
  adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1
  sleep 25
  # a permission prompt can sit on top of the app and stall its startup await
  if [ "$(focus_pkg)" != "$P" ]; then
    say "info dialog stole focus: $(focus_pkg)"
    adb shell input keyevent KEYCODE_BACK >/dev/null 2>&1
    sleep 3
    say "info focus after back: $(focus_pkg)"
  fi
  sleep 20
}

# ---- 1. inside Ramadan
set_date "022012002027.00"
geo
# first launch so the app creates its own prefs folder, then seed the location
# into it and relaunch, the way the release smoke test does it
launch
seed_prefs
launch
adb logcat -d > $O/logcat_ramadan.txt 2>&1
adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus > $O/focus.txt 2>&1
adb shell cat $PREFS > $O/prefs_ramadan.xml 2>&1
say "info focus: $(cat $O/focus.txt | tr -d '\r')"
say "info services line: $(grep -m1 'AdhanAlarmService initialized' $O/logcat_ramadan.txt | sed 's/^.*: //')"
say "info hijri line: $(grep -m1 'HijriService: Current Hijri month' $O/logcat_ramadan.txt | sed 's/^.*: //')"
say "info armed line: $(grep -m1 'Armed .* Ramadan alarms' $O/logcat_ramadan.txt | sed 's/^.*: //')"
adb shell dumpsys alarm > $O/alarms_ramadan.txt 2>&1
N=$(grep -c "com.sakeena.ACTION_ALARM_SUHOOR" $O/alarms_ramadan.txt)
[ "$N" -gt 0 ] && say "PASS suhoor alarms armed inside Ramadan ($N entries in dumpsys alarm)" || say "FAIL no suhoor alarms armed inside Ramadan"
say "info: Ramadan alarms armed line: $(grep -i 'Armed .* Ramadan alarms' $O/logcat_ramadan.txt | tail -1 | sed 's/^.*: //')"

# ---- 2. the receiver posts the notification
adb logcat -c
adb shell am broadcast -a com.sakeena.ACTION_ALARM_SUHOOR -n $P/.AdhanAlarmReceiver --ei alarm_id 830 > $O/broadcast.txt 2>&1
sleep 10
adb shell dumpsys notification --noredact > $O/notif.txt 2>&1
grep -q "وقت السحور" $O/notif.txt && say "PASS suhoor notification posted with the suhoor title" || say "FAIL suhoor notification title not found"
grep -q "باقي نص ساعة على الفجر" $O/notif.txt && say "PASS suhoor notification carries the suhoor body" || say "FAIL suhoor notification body not found"
adb exec-out screencap -p > $O/notification.png 2>/dev/null

# ---- 3. outside Ramadan the range cancel clears them
set_date "071512002027.00"
launch
adb shell dumpsys alarm > $O/alarms_outside.txt 2>&1
M=$(grep -c "com.sakeena.ACTION_ALARM_SUHOOR" $O/alarms_outside.txt)
[ "$M" -eq 0 ] && say "PASS no suhoor alarms armed outside Ramadan" || say "FAIL $M suhoor alarms still armed outside Ramadan"

say "done"
