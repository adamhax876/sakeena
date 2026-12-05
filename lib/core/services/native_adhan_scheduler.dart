import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'hijri_service.dart';
import 'native_audio_service.dart';
import 'prayer_time_service.dart';

/// Native action names (must match AdhanAlarmReceiver.kt).
const String kActionSuhoor = 'com.sakeena.ACTION_ALARM_SUHOOR';
const String kActionPreMaghribQuran = 'com.sakeena.ACTION_ALARM_PRE_MAGHRIB_QURAN';
const String kActionIftarCannon = 'com.sakeena.ACTION_ALARM_IFTAR_CANNON';

/// Alarm ids for Ramadan reminders. Day 0 keeps the old fixed ids (760/761) so
/// the "today" scheduling in main.dart replaces the same alarm instead of doubling it.
int quranAlarmId(int day) => day == 0 ? 760 : 7000 + day * 10 + 1;
int cannonAlarmId(int day) => day == 0 ? 761 : 7000 + day * 10 + 2;
int suhoorAlarmId(int day) => 7000 + day * 10 + 3;

const Duration kSuhoorBeforeFajr = Duration(minutes: 30);
const Duration kQuranBeforeMaghrib = Duration(minutes: 42, seconds: 25);
const Duration kCannonBeforeMaghrib = Duration(seconds: 10);

/// Schedules the native adhan alarms, and the Ramadan reminders (suhoor, pre-Maghrib
/// Quran, iftar cannon) on every Ramadan day, for the next [days] days in one go.
/// The alarms are saved natively, so they keep working (and are re-armed after a
/// restart) even if the app is not opened for days. Opening the app re-arms the window.
Future<void> scheduleNativeAdhanWindow({int days = 30}) async {
  try {
    final service = PrayerTimeService.instance;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_ramadan_today', HijriService.instance.isRamadan);

    final now = DateTime.now();
    var count = 0;
    var ramadanCount = 0;
    final widgetItems = <Map<String, Object>>[];
    const names = ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
    for (var day = 0; day < days; day++) {
      final date = now.add(Duration(days: day));
      final times = service.timesFor(date);
      if (times == null) continue;
      final ramadan = HijriService.instance.isRamadanOn(date);
      final prayers = [
        (times.fajr, 1),
        (times.dhuhr, 2),
        (times.asr, 3),
        (times.maghrib, 4),
        (times.isha, 5),
      ];
      for (final prayer in prayers) {
        if (prayer.$1.isAfter(now)) {
          widgetItems.add({
            'name': names[prayer.$2 - 1],
            'time': prayer.$1.millisecondsSinceEpoch,
          });
          // id = day * 10 + prayer number (1..5). Day 0 keeps the old ids 1..5.
          await NativeAudioService.instance.scheduleAdhanAlarm(
            prayer.$1,
            day * 10 + prayer.$2,
            ramadan: ramadan,
          );
          count++;
        }
      }

      final native = NativeAudioService.instance;
      if (ramadan) {
        final suhoor = times.fajr.subtract(kSuhoorBeforeFajr);
        if (suhoor.isAfter(now)) {
          await native.scheduleCustomAlarm(kActionSuhoor, suhoorAlarmId(day), suhoor);
          ramadanCount++;
        }
        final quran = times.maghrib.subtract(kQuranBeforeMaghrib);
        if (quran.isAfter(now)) {
          await native.scheduleCustomAlarm(kActionPreMaghribQuran, quranAlarmId(day), quran);
          ramadanCount++;
        }
        final cannon = times.maghrib.subtract(kCannonBeforeMaghrib);
        if (cannon.isAfter(now)) {
          await native.scheduleCustomAlarm(kActionIftarCannon, cannonAlarmId(day), cannon);
          ramadanCount++;
        }
      } else {
        // A day that is no longer Ramadan (Hijri adjustment changed): drop its old reminders.
        await native.cancelAlarm(suhoorAlarmId(day));
        await native.cancelAlarm(cannonAlarmId(day));
        await native.cancelAlarm(quranAlarmId(day));
      }
    }
    await NativeAudioService.instance.updateWidgetSchedule(jsonEncode(widgetItems));
    debugPrint('Scheduled $count native adhan alarms and $ramadanCount Ramadan alarms for the next $days days');
  } catch (e) {
    debugPrint('Error scheduling native adhan window: $e');
  }
}

/// Re-arms today's Ramadan-only alarms (pre-Maghrib Quran, iftar cannon) from the
/// current (adjusted) Hijri date. Call after the Hijri adjustment changes.
Future<void> scheduleRamadanAlarmsForToday() async {
  try {
    if (!HijriService.instance.isRamadan) return;
    final maghrib = PrayerTimeService.instance.maghrib;
    if (maghrib == null) return;
    final quranTime = maghrib.subtract(const Duration(minutes: 42, seconds: 25));
    if (quranTime.isAfter(DateTime.now())) {
      await NativeAudioService.instance.schedulePreMaghribQuranAlarm(quranTime);
    }
    final cannonTime = maghrib.subtract(const Duration(seconds: 10));
    if (cannonTime.isAfter(DateTime.now())) {
      await NativeAudioService.instance.scheduleIftarCannonAlarm(cannonTime);
    }
  } catch (e) {
    debugPrint('scheduleRamadanAlarmsForToday error: $e');
  }
}
