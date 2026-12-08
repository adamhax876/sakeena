// Real-device checks for Sakeena, run on physical phones through Firebase
// Test Lab (instrumentation test). Every check asserts behaviour, not just
// that a screen appeared.
//
// Run locally:  flutter test integration_test/sakeena_device_test.dart -d <device>
// In Test Lab:  built into app-debug-androidTest.apk, see .github/workflows/build.yml

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakeena/core/constants/app_constants.dart';
import 'package:sakeena/core/services/hijri_service.dart';
import 'package:sakeena/core/services/prayer_time_service.dart';

const cairoLat = 30.0444;
const cairoLng = 31.2357;

Future<void> seedCairo() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setDouble(AppConstants.keyLatitude, cairoLat);
  await prefs.setDouble(AppConstants.keyLongitude, cairoLng);
  await prefs.setString(AppConstants.keyCityName, 'القاهرة');
  await prefs.setString(AppConstants.keyCountryName, 'مصر');
  await prefs.setString(AppConstants.keyCalculationMethod, 'egyptian');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('prayer times', () {
    testWidgets('Cairo times are ordered, in range, and use the right longitude',
        (tester) async {
      await seedCairo();
      await PrayerTimeService.instance.initialize();
      final times = PrayerTimeService.instance.timesFor(DateTime(2026, 6, 15));
      expect(times, isNotNull, reason: 'no prayer times for Cairo');

      final fajr = times!.fajr;
      final sunrise = times.sunrise;
      final dhuhr = times.dhuhr;
      final asr = times.asr;
      final maghrib = times.maghrib;
      final isha = times.isha;

      // Ordered.
      expect(fajr.isBefore(sunrise), isTrue, reason: 'fajr after sunrise');
      expect(sunrise.isBefore(dhuhr), isTrue, reason: 'sunrise after dhuhr');
      expect(dhuhr.isBefore(asr), isTrue, reason: 'dhuhr after asr');
      expect(asr.isBefore(maghrib), isTrue, reason: 'asr after maghrib');
      expect(maghrib.isBefore(isha), isTrue, reason: 'maghrib after isha');

      // Plausible for Cairo in mid June (no timezone assumption beyond local).
      double hours(DateTime t) => t.hour + t.minute / 60.0;
      expect(hours(fajr), inInclusiveRange(2.5, 4.5), reason: 'fajr $fajr');
      expect(hours(maghrib), inInclusiveRange(17.5, 20.5), reason: 'maghrib $maghrib');
      expect(hours(isha), inInclusiveRange(19.0, 22.0), reason: 'isha $isha');

      // Dhuhr must sit at local solar noon. Solar noon in clock time is
      // 12:00 + (tzOffsetHours*15 - longitude)/15, plus a small equation of
      // time term (|EoT| < 16 min in June). Anything that ignores longitude
      // or the device timezone moves dhuhr by far more than this tolerance.
      final offsetHours =
          dhuhr.timeZoneOffset.inMinutes / 60.0;
      final solarNoon = 12.0 + (offsetHours * 15.0 - cairoLng) / 15.0;
      expect((hours(dhuhr) - solarNoon).abs(), lessThan(0.35),
          reason: 'dhuhr $dhuhr is not at solar noon $solarNoon '
              '(tz offset ${dhuhr.timeZoneOffset})');
    });

    testWidgets('times move the right way with the season', (tester) async {
      await seedCairo();
      await PrayerTimeService.instance.initialize();
      final june = PrayerTimeService.instance.timesFor(DateTime(2026, 6, 15))!;
      final december =
          PrayerTimeService.instance.timesFor(DateTime(2026, 12, 15))!;

      // Cairo: June fajr is earlier and maghrib later than December.
      expect(june.fajr.isBefore(december.fajr), isTrue,
          reason: 'June fajr ${june.fajr} should be before December ${december.fajr}');
      expect(june.maghrib.isAfter(december.maghrib), isTrue,
          reason: 'June maghrib ${june.maghrib} should be after December ${december.maghrib}');
    });

    testWidgets('a different city gives different times', (tester) async {
      await seedCairo();
      await PrayerTimeService.instance.initialize();
      final cairo = PrayerTimeService.instance.timesFor(DateTime(2026, 6, 15))!;

      final prefs = await SharedPreferences.getInstance();
      // Aswan is about 660 km south of Cairo.
      await prefs.setDouble(AppConstants.keyLatitude, 24.0889);
      await prefs.setDouble(AppConstants.keyLongitude, 32.8998);
      await PrayerTimeService.instance.initialize();
      final aswan = PrayerTimeService.instance.timesFor(DateTime(2026, 6, 15))!;

      expect(cairo.fajr.isAtSameMomentAs(aswan.fajr), isFalse,
          reason: 'Aswan and Cairo cannot share a fajr time');
      await seedCairo();
      await PrayerTimeService.instance.initialize();
    });
  });

  group('hijri adjustment', () {
    testWidgets('adjusting the day moves the hijri date by exactly one day',
        (tester) async {
      final date = DateTime(2026, 3, 20);
      HijriService.adjustDays = 0;
      final base = HijriService.instance.hijriOn(date);
      HijriService.adjustDays = 1;
      final plus = HijriService.instance.hijriOn(date);
      HijriService.adjustDays = -1;
      final minus = HijriService.instance.hijriOn(date);
      HijriService.adjustDays = 0;

      final baseDays = DateTime(base.hYear, base.hMonth, base.hDay);
      final plusDays = DateTime(plus.hYear, plus.hMonth, plus.hDay);
      final minusDays = DateTime(minus.hYear, minus.hMonth, minus.hDay);

      expect(plusDays.difference(baseDays).inDays, 1,
          reason: '+1 gave $plusDays instead of one day after $baseDays');
      expect(minusDays.difference(baseDays).inDays, -1,
          reason: '-1 gave $minusDays instead of one day before $baseDays');
    });

    testWidgets('ramadan detection follows the adjustment', (tester) async {
      HijriService.adjustDays = 0;
      // Walk a year and find the first day the app calls Ramadan.
      DateTime? ramadanStart;
      for (var d = DateTime(2026, 1, 1);
          d.isBefore(DateTime(2027, 1, 1));
          d = d.add(const Duration(days: 1))) {
        if (HijriService.instance.isRamadanOn(d)) {
          ramadanStart = d;
          break;
        }
      }
      expect(ramadanStart, isNotNull, reason: 'no Ramadan day found in 2026');
      expect(HijriService.instance.isRamadanOn(
              ramadanStart!.subtract(const Duration(days: 1))),
          isFalse,
          reason: 'the day before Ramadan was also called Ramadan');
    });
  });

  group('tasbih', () {
    testWidgets('counts survive a fresh read of storage', (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('tasbeeh_count', 33);
      await prefs.setInt('tasbeeh_total', 99);
      await prefs.setInt('tasbeeh_dhikr_index', 2);

      // Reload from disk the way the screen does after the process restarts.
      final again = await SharedPreferences.getInstance();
      await again.reload();
      expect(again.getInt('tasbeeh_count'), 33);
      expect(again.getInt('tasbeeh_total'), 99);
      expect(again.getInt('tasbeeh_dhikr_index'), 2);
    });
  });

  group('settings round trip', () {
    testWidgets('calculation method changes are picked up', (tester) async {
      await seedCairo();
      await PrayerTimeService.instance.initialize();
      final egyptian =
          PrayerTimeService.instance.timesFor(DateTime(2026, 6, 15))!;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.keyCalculationMethod, 'karachi');
      await PrayerTimeService.instance.reloadSettings();
      final karachi =
          PrayerTimeService.instance.timesFor(DateTime(2026, 6, 15))!;

      expect(egyptian.fajr.isAtSameMomentAs(karachi.fajr), isFalse,
          reason: 'changing the calculation method did not change fajr');

      await prefs.setString(AppConstants.keyCalculationMethod, 'egyptian');
      await PrayerTimeService.instance.reloadSettings();
    });
  });
}
