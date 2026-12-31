import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'hijri_service.dart';
import 'native_audio_service.dart';
import 'prayer_time_service.dart';

/// Schedules the native adhan alarms for the next [days] days in one go.
/// The alarms are saved natively, so they keep working (and are re-armed after a
/// restart) even if the app is not opened for days.
Future<void> scheduleNativeAdhanWindow({int days = 14}) async {
  try {
    final service = PrayerTimeService.instance;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_ramadan_today', HijriService.instance.isRamadan);

    final now = DateTime.now();
    var count = 0;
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
    }
    await NativeAudioService.instance.updateWidgetSchedule(jsonEncode(widgetItems));
    debugPrint('Scheduled $count native adhan alarms for the next $days days');
  } catch (e) {
    debugPrint('Error scheduling native adhan window: $e');
  }
}
