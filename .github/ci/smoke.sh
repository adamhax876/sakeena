#!/usr/bin/env bash
# Emulator test for Sakeena. Runs on the CI emulator (Android 14, google_apis, adb root allowed).
# Never fails the job by itself: it writes smoke-out/summary.txt with PASS/FAIL lines.
P=com.sakeena.sakeena
# Every adb call gets a time limit so a stuck call cannot hang the whole job.
ADB_BIN=$(command -v adb)
adb() { timeout 90 "$ADB_BIN" "$@"; }
O=smoke-out
mkdir -p $O
S=$O/summary.txt
: > $S
say() { echo "$*" | tee -a $S; }
APK=$(ls app-*x86_64*debug.apk | head -1)

adb root >/dev/null 2>&1; sleep 3; adb wait-for-device
say "device: $(adb shell getprop ro.build.version.release) sdk $(adb shell getprop ro.build.version.sdk) size $(adb shell wm size | tr -d '\r')"
adb install -r -g $APK > $O/install.txt 2>&1 && say "PASS install" || say "FAIL install"
adb shell appops set $P SCHEDULE_EXACT_ALARM allow >/dev/null 2>&1

WH=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1)
W=${WH%x*}; H=${WH#*x}
CX=$((W/2)); CY=$((H/2))

launch() { adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }
snap() { adb exec-out screencap -p > $O/$1.png 2>/dev/null; }
dumpui() { adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb shell cat /sdcard/ui.xml > $O/$1.xml 2>/dev/null; }

PREFS=/data/data/$P/shared_prefs/FlutterSharedPreferences.xml
STORE=/data/data/$P/shared_prefs/sakeena_native_alarms.xml
UID_APP=$(adb shell stat -c %u /data/data/$P 2>/dev/null | tr -d '\r')

# first launch so the app creates its folders; gather UI dump for later
launch; sleep 30
snap first_launch; dumpui first_launch_ui
PID=$(adb shell pidof $P | tr -d '\r')
[ -n "$PID" ] && say "PASS app running after launch (pid $PID)" || say "FAIL app not running after launch"
adb logcat -d > $O/logcat_launch.txt
grep -q "FATAL EXCEPTION" $O/logcat_launch.txt && say "FAIL crash at launch" || say "PASS no crash at launch"
adb shell dumpsys alarm 2>/dev/null | grep -B1 -A6 "$P" > $O/alarms_after_launch.txt
say "info: alarm entries for app after launch: $(grep -c "$P" $O/alarms_after_launch.txt)"
adb shell cat $PREFS > $O/prefs_after_launch.xml 2>&1
adb shell cat $STORE > $O/store_after_launch.xml 2>&1
say "info: saved native alarms after launch: $(grep -c '<string name=' $O/store_after_launch.xml 2>/dev/null)"

setm() {
  adb shell cat $PREFS > $O/p.xml 2>/dev/null
  if grep -q "<map" $O/p.xml; then
    sed -e 's|<string name="flutter.selected_muezzin">[^<]*</string>||' -e "s|</map>|<string name=\"flutter.selected_muezzin\">$1</string></map>|" $O/p.xml > $O/p2.xml
  else
    printf '<?xml version="1.0" encoding="utf-8" standalone="yes" ?>\n<map><string name="flutter.selected_muezzin">%s</string></map>\n' "$1" > $O/p2.xml
  fi
  adb push $O/p2.xml /data/local/tmp/p2.xml >/dev/null
  adb shell "mkdir -p /data/data/$P/shared_prefs; cat /data/local/tmp/p2.xml > $PREFS; chown $UID_APP:$UID_APP $PREFS; chmod 660 $PREFS; restorecon $PREFS" >/dev/null 2>&1
  say "info prefs after setm: $(adb shell grep -o 'selected_muezzin[^/]*' $PREFS | tr -d '\r')"
}

remove_task() {
  adb shell input keyevent KEYCODE_HOME; sleep 2
  adb shell input swipe $CX $((H-4)) $CX $((H*45/100)) 600; sleep 3
  snap recents_$1
  adb shell input swipe $CX $((H*45/100)) $CX 60 150; sleep 3
  snap after_swipe_$1
  if adb shell dumpsys activity recents 2>/dev/null | grep -q "$P"; then
    adb shell input keyevent KEYCODE_APP_SWITCH; sleep 2
    adb shell input swipe $CX $((H*45/100)) $CX 60 150; sleep 3
  fi
  adb shell dumpsys activity recents > $O/recents_after_$1.txt 2>&1
  if grep -q "$P" $O/recents_after_$1.txt; then say "WARN [$1] task still listed in recents after swipe (swipe may have missed)"; else say "PASS [$1] task removed from recents (swiped away)"; fi
}

cycle() {
  M=$1; ID=$2; SECS=$3
  say "=== cycle muezzin=$M ==="
  adb shell am force-stop $P; sleep 2
  setm $M
  NOW=$(adb shell date +%s | tr -d '\r')
  T=$(( (NOW + SECS) * 1000 ))
  printf '<?xml version="1.0" encoding="utf-8" standalone="yes" ?>\n<map><string name="%s">{"action":"com.sakeena.ACTION_ALARM_ADHAN","time":%s,"ramadan":false}</string></map>\n' $ID $T > $O/store.xml
  adb push $O/store.xml /data/local/tmp/store.xml >/dev/null
  adb shell "cat /data/local/tmp/store.xml > $STORE; chown $UID_APP:$UID_APP $STORE; chmod 660 $STORE; restorecon $STORE" >/dev/null 2>&1
  launch; sleep 15
  adb logcat -c
  # the app re-arms saved alarms on clock-change / boot broadcasts
  adb shell am broadcast -a android.intent.action.TIME_SET -n $P/.BootReceiver >/dev/null 2>&1; sleep 3
  adb shell dumpsys alarm > $O/alarm_dump_$M.txt 2>&1
  if grep -q "ACTION_ALARM_ADHAN" $O/alarm_dump_$M.txt; then say "PASS [$M] test alarm armed in AlarmManager"; else say "FAIL [$M] test alarm not found in AlarmManager"; fi
  remove_task $M
  adb shell dumpsys alarm > $O/alarm_dump_after_swipe_$M.txt 2>&1
  if grep -q "ACTION_ALARM_ADHAN" $O/alarm_dump_after_swipe_$M.txt; then say "PASS [$M] alarm still armed after swipe-away"; else say "FAIL [$M] alarm gone after swipe-away"; fi
  say "info [$M] app process after swipe: '$(adb shell pidof $P | tr -d '\r')'"
  adb logcat -d > $O/logcat_after_swipe_$M.txt
  # wait for alarm time
  NOW2=$(adb shell date +%s | tr -d '\r'); WAIT=$(( NOW + SECS - NOW2 + 12 )); [ $WAIT -gt 0 ] && sleep $WAIT
  adb logcat -d > $O/logcat_fire_$M.txt
  grep -q "AdhanAlarmReceiver.*Alarm received: com.sakeena.ACTION_ALARM_ADHAN" $O/logcat_fire_$M.txt && say "PASS [$M] alarm fired and receiver ran after swipe-away" || say "FAIL [$M] receiver did not run"
  say "info [$M] log: $(grep -E 'Muezzin from prefs|Starting adhan with muezzin|Playing resource ID|playAudio called' $O/logcat_fire_$M.txt | sed 's/^.*D //' | tr '\n' ';')"
  say "info [$M] prefs at fire: $(adb shell grep -o 'selected_muezzin[^/]*' $PREFS | tr -d '\r')"
  grep -q "Muezzin from prefs: $M" $O/logcat_fire_$M.txt && say "PASS [$M] muezzin read = $M" || say "FAIL [$M] muezzin not read as $M"
  grep -q "Playing resource ID" $O/logcat_fire_$M.txt && say "PASS [$M] raw audio resource found" || say "FAIL [$M] audio resource missing"
  grep -q "Audio playback started" $O/logcat_fire_$M.txt && say "PASS [$M] MediaPlayer started playing" || say "FAIL [$M] audio did not start"
  grep -q "MediaPlayer error" $O/logcat_fire_$M.txt && say "FAIL [$M] MediaPlayer error" 
  adb shell dumpsys activity services $P > $O/services_$M.txt 2>&1
  grep -A8 "AdhanAudioService" $O/services_$M.txt | grep -q "isForeground=true" && say "PASS [$M] AdhanAudioService running in foreground" || say "WARN [$M] could not confirm foreground service state"
  adb shell dumpsys audio > $O/audio_$M.txt 2>&1
  grep -iE "players:|state:started|usage=USAGE_ALARM" $O/audio_$M.txt | head -5 >> $S
  snap fire_$M
  # stop path (native service stop action)
  adb logcat -c
  adb shell am startservice -n $P/.AdhanAudioService -a com.sakeena.ACTION_STOP >/dev/null 2>&1; sleep 6
  adb logcat -d > $O/logcat_stop_$M.txt
  adb shell dumpsys activity services $P > $O/services_stopped_$M.txt 2>&1
  if grep -q "AdhanAudioService" $O/services_stopped_$M.txt; then say "WARN [$M] AdhanAudioService still listed after stop (may still fade out)"; else say "PASS [$M] AdhanAudioService gone after stop"; fi
}

cycle sabah 97 150
cycle aaqib 96 120

# UI best effort: Settings test button and stop button
launch; sleep 10; dumpui ui_home
# ---- Ramadan window + widget phase: move the emulator clock into Ramadan 2027 ----
say "=== ramadan window + widget ==="
if adb shell dumpsys appwidget 2>/dev/null | grep -q "PrayerWidgetProvider"; then say "PASS widget provider registered with AppWidgetService"; else say "FAIL widget provider not registered"; fi
adb shell am force-stop $P; sleep 2
# The emulator has no GPS fix and the app waits on its permissions screen at first start, so seed a saved location (Cairo) and mark permissions as done, like a phone that already got one.
adb shell cat $PREFS > $O/px.xml 2>/dev/null
sed -e 's|<string name="flutter.latitude">[^<]*</string>||' -e 's|<string name="flutter.longitude">[^<]*</string>||' -e 's|<boolean name="flutter.permissions_granted"[^>]*>||' -e 's|<boolean name="flutter.battery_optimization_requested"[^>]*>||' \
    -e 's|</map>|<boolean name="flutter.permissions_granted" value="true" /><boolean name="flutter.battery_optimization_requested" value="true" /><string name="flutter.latitude">VGhpcyBpcyB0aGUgcHJlZml4IGZvciBEb3VibGUu30.0444</string><string name="flutter.longitude">VGhpcyBpcyB0aGUgcHJlZml4IGZvciBEb3VibGUu31.2357</string></map>|' $O/px.xml > $O/px2.xml
adb push $O/px2.xml /data/local/tmp/px2.xml >/dev/null
adb shell "cat /data/local/tmp/px2.xml > $PREFS; chown $UID_APP:$UID_APP $PREFS; chmod 660 $PREFS; restorecon $PREFS" >/dev/null 2>&1
say "info: saved location lines in prefs: $(adb shell grep -c flutter.latitude $PREFS 2>&1 | tr -d '\r')"
adb shell settings put global auto_time 0 >/dev/null 2>&1
adb shell settings put global auto_time_zone 0 >/dev/null 2>&1
adb shell date 022010002027.00 >/dev/null 2>&1
say "info: emulator date now: $(adb shell date | tr -d '\r')"
adb logcat -c
launch; sleep 60
adb shell cat $STORE > $O/store_ramadan.xml 2>&1
adb shell cat /data/data/$P/shared_prefs/sakeena_widget.xml > $O/widget_store.xml 2>&1
SU=$(grep -c 'ACTION_ALARM_SUHOOR' $O/store_ramadan.xml)
CA=$(grep -c 'ACTION_ALARM_IFTAR_CANNON' $O/store_ramadan.xml)
QU=$(grep -c 'ACTION_ALARM_PRE_MAGHRIB_QURAN' $O/store_ramadan.xml)
AD=$(grep -c 'ACTION_ALARM_ADHAN' $O/store_ramadan.xml)
say "info: saved alarms in Ramadan window: suhoor=$SU cannon=$CA quran=$QU adhan=$AD"
[ "$SU" -ge 20 ] && say "PASS suhoor alarms saved for many days ($SU)" || say "FAIL suhoor alarms for few days ($SU)"
[ "$CA" -ge 20 ] && say "PASS iftar cannon alarms saved for many days ($CA)" || say "FAIL iftar cannon alarms for few days ($CA)"
[ "$QU" -ge 20 ] && say "PASS pre-Maghrib Quran alarms saved for many days ($QU)" || say "FAIL pre-Maghrib Quran alarms for few days ($QU)"
adb shell dumpsys alarm > $O/alarm_dump_ramadan.txt 2>&1
say "info: suhoor entries in AlarmManager dump: $(grep -c 'ACTION_ALARM_SUHOOR' $O/alarm_dump_ramadan.txt)"
grep -q 'name="schedule"' $O/widget_store.xml && say "PASS widget schedule saved by the app" || say "FAIL widget schedule missing"
adb logcat -d > $O/logcat_ramadan.txt
grep -E 'PrayerWidget' $O/logcat_ramadan.txt | tail -3 | sed 's/^/info widget log: /' | tee -a $S
grep -q 'PrayerWidget.*refreshAll: next prayer [^n]' $O/logcat_ramadan.txt && say "PASS widget finds the next prayer" || say "FAIL widget did not find a next prayer"
# fire a suhoor alarm for real: seed one 40s ahead
NOW=$(adb shell date +%s | tr -d '\r'); T=$(( (NOW + 40) * 1000 ))
adb shell am force-stop $P; sleep 2
printf '<?xml version="1.0" encoding="utf-8" standalone="yes" ?>\n<map><string name="7003">{"action":"com.sakeena.ACTION_ALARM_SUHOOR","time":%s,"ramadan":true}</string></map>\n' $T > $O/store_su.xml
adb push $O/store_su.xml /data/local/tmp/store_su.xml >/dev/null
adb shell "cat /data/local/tmp/store_su.xml > $STORE; chown $UID_APP:$UID_APP $STORE; chmod 660 $STORE; restorecon $STORE" >/dev/null 2>&1
adb logcat -c
adb shell am broadcast -a android.intent.action.TIME_SET -n $P/.BootReceiver >/dev/null 2>&1; sleep 55
adb logcat -d > $O/logcat_suhoor.txt
grep -q 'AdhanAlarmReceiver.*Showing suhoor reminder' $O/logcat_suhoor.txt && say "PASS suhoor alarm fired and showed the reminder" || say "FAIL suhoor alarm did not fire"
adb shell dumpsys notification --noredact 2>/dev/null | grep -q 'suhoor_notification_channel' && say "PASS suhoor notification channel exists" || say "WARN suhoor channel not seen in dumpsys"
adb exec-out screencap -p > $O/suhoor_screen.png 2>/dev/null
adb shell cmd statusbar expand-notifications >/dev/null 2>&1; sleep 2; adb exec-out screencap -p > $O/suhoor_shade.png 2>/dev/null
adb shell date $(date -u +%m%d%H%M%Y.%S) >/dev/null 2>&1
say "=== summary ==="
grep -c '^PASS' $S | sed 's/^/PASS count: /' | tee -a $S
grep -c '^FAIL' $S | sed 's/^/FAIL count: /' | tee -a $S
exit 0
