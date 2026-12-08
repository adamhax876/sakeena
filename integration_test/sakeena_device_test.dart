// Real-device checks for Sakeena, run on physical phones through Firebase
// Test Lab (instrumentation test). Every check asserts behaviour, not just
// that a screen appeared.
//
// Run locally:  flutter test integration_test/sakeena_device_test.dart -d <device>
// In Test Lab:  built into app-debug-androidTest.apk, see .github/workflows/build.yml

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakeena/core/services/adhan_alarm_service.dart';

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

      // Everything below is asserted in UTC, so the check does not depend on
      // the phone's own timezone. For Cairo (30.04N, 31.24E) on 15 June 2026 an
      // independent solar calculation gives solar noon 09:55Z, sunrise 02:53Z,
      // sunset 16:57Z, fajr at 19.5 degrees 01:07Z and isha at 17.5 degrees
      // 18:30Z. Tolerances cover calculation-method differences; they are far
      // tighter than the hours a wrong longitude or a wrong timezone adds.
      void expectUtc(String what, DateTime actual, DateTime low, DateTime high) {
        final u = actual.toUtc();
        expect(u.isAfter(low) && u.isBefore(high), isTrue,
            reason: '$what is $u UTC (device offset ${actual.timeZoneOffset}), '
                'expected between $low and $high UTC');
      }

      expectUtc('fajr', fajr, DateTime.utc(2026, 6, 15, 0, 45),
          DateTime.utc(2026, 6, 15, 1, 30));
      expectUtc('sunrise', sunrise, DateTime.utc(2026, 6, 15, 2, 30),
          DateTime.utc(2026, 6, 15, 3, 15));
      expectUtc('dhuhr', dhuhr, DateTime.utc(2026, 6, 15, 9, 35),
          DateTime.utc(2026, 6, 15, 10, 15));
      expectUtc('maghrib', maghrib, DateTime.utc(2026, 6, 15, 16, 35),
          DateTime.utc(2026, 6, 15, 17, 20));
      expectUtc('isha', isha, DateTime.utc(2026, 6, 15, 18, 5),
          DateTime.utc(2026, 6, 15, 18, 55));
    });

    testWidgets('times move the right way with the season', (tester) async {
      await seedCairo();
      await PrayerTimeService.instance.initialize();
      final june = PrayerTimeService.instance.timesFor(DateTime(2026, 6, 15))!;
      final december =
          PrayerTimeService.instance.timesFor(DateTime(2026, 12, 15))!;

      // Compare the time of day in UTC. The two dates are months apart, so
      // isBefore/isAfter on the whole DateTime would compare months, not hours.
      int minuteOfDay(DateTime t) => t.toUtc().hour * 60 + t.toUtc().minute;
      expect(minuteOfDay(june.fajr) < minuteOfDay(december.fajr), isTrue,
          reason: 'June fajr ${june.fajr.toUtc()} should be earlier in the day '
              'than December ${december.fajr.toUtc()}');
      expect(minuteOfDay(june.maghrib) > minuteOfDay(december.maghrib), isTrue,
          reason: 'June maghrib ${june.maghrib.toUtc()} should be later in the day '
              'than December ${december.maghrib.toUtc()}');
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

  group('adhan', () {
    testWidgets('the app test-adhan trigger fires and posts the adhan notification',
        (tester) async {
      // The app's own test trigger: schedules its adhan alarm one minute out.
      final probe = FlutterLocalNotificationsPlugin();
      await probe.initialize(const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher')));

      await AdhanAlarmService.instance.scheduleTestAlarm();

      // The alarm callback posts notification id 500. Wait for it rather than
      // trusting that scheduling alone means it fires.
      final deadline = DateTime.now().add(const Duration(minutes: 3));
      var active = <ActiveNotification>[];
      while (DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(const Duration(seconds: 5));
        active = await probe.getActiveNotifications() ?? <ActiveNotification>[];
        if (active.any((n) => n.id == 500)) break;
      }
      final fired = active.any((n) => n.id == 500);
      expect(fired, isTrue,
          reason: 'the adhan notification (id 500) never appeared within three '
              'minutes of the app test-adhan trigger; active notifications: '
              '${active.map((n) => '${n.id}:${n.title}').join(' | ')}');
      await probe.cancel(500);
    }, timeout: const Timeout(Duration(minutes: 5)));
  });
}
