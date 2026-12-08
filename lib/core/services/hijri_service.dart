import 'package:hijri/hijri_calendar.dart';
import 'package:flutter/foundation.dart';
import '../constants/app_constants.dart';

class HijriService {
  static HijriService? _instance;
  
  HijriService._();
  
  static HijriService get instance {
    _instance ??= HijriService._();
    return _instance!;
  }

  /// Manual correction in days (-2..+2) to match the official moon sighting (Dar al-Ifta).
  static int adjustDays = 0;

  HijriCalendar get today => hijriOn(DateTime.now());

  HijriCalendar hijriOn(DateTime date) =>
      HijriCalendar.fromDate(date.add(Duration(days: adjustDays)));

  bool isRamadanOn(DateTime date) =>
      _simulateRamadan || hijriOn(date).hMonth == AppConstants.ramadanMonth;

  /// Arabic-Indic digits, so dates read like the rest of the Arabic copy.
  static String arabicDigits(String value) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    return value.replaceAllMapped(
        RegExp(r'[0-9]'), (m) => digits[int.parse(m[0]!)]);
  }

  String get hijriDateFormatted {
    final hijri = today;
    final monthName = AppConstants.hijriMonthsAr[hijri.hMonth - 1];
    final day = arabicDigits(hijri.hDay.toString());
    final year = arabicDigits(hijri.hYear.toString());
    return '$day $monthName $year';
  }

  String get gregorianDateFormatted {
    final now = DateTime.now();
    final months = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
    ];
    final day = arabicDigits(now.day.toString());
    final year = arabicDigits(now.year.toString());
    return '$day ${months[now.month - 1]} $year';
  }

  String get dayName {
    final dayOfWeek = DateTime.now().weekday;
    return AppConstants.dayNamesAr[dayOfWeek] ?? '';
  }

  // Ramadan simulation mode for testing
  static bool _simulateRamadan = false;
  
  /// Enable/disable Ramadan simulation for testing
  static void setSimulateRamadan(bool value) {
    _simulateRamadan = value;
    debugPrint('HijriService: Ramadan simulation mode = $value');
  }
  
  /// Check if Ramadan simulation is active
  static bool get isSimulatingRamadan => _simulateRamadan;

  bool get isRamadan {
    // If simulation mode is on, return true
    if (_simulateRamadan) {
      debugPrint('HijriService: Ramadan simulation ACTIVE');
      return true;
    }
    
    final month = today.hMonth;
    debugPrint('HijriService: Current Hijri month = $month, Ramadan month = ${AppConstants.ramadanMonth}, isRamadan = ${month == AppConstants.ramadanMonth}');
    return month == AppConstants.ramadanMonth;
  }

  bool get isWhiteDay => AppConstants.whiteDays.contains(today.hDay);

  bool get isFriday => DateTime.now().weekday == DateTime.friday;

  bool get isFridayNight {
    final now = DateTime.now();
    // Thursday after Maghrib or Friday before Maghrib
    return (now.weekday == DateTime.thursday && now.hour >= 18) ||
           (now.weekday == DateTime.friday && now.hour < 18);
  }

  bool get isMondayFastingReminder {
    // Sunday - remind about Monday fasting
    return DateTime.now().weekday == DateTime.sunday;
  }

  bool get isThursdayFastingReminder {
    // Wednesday - remind about Thursday fasting
    return DateTime.now().weekday == DateTime.wednesday;
  }

  /// Gregorian date (date only) of day 1 of Hijri month [month] in the year that
  /// follows today's, honoring [adjustDays]. If that day already passed this
  /// Hijri year, the next year is used.
  DateTime _nextMonthStart(int month) {
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final h = today;
    var year = h.hYear;
    DateTime start(int y) {
      final g = HijriCalendar().hijriToGregorian(y, month, 1);
      // Our displayed Hijri date = calendar date + adjustDays, so the real
      // Gregorian day of month start moves the opposite way.
      return DateTime(g.year, g.month, g.day).subtract(Duration(days: adjustDays));
    }
    var d = start(year);
    if (d.isBefore(todayDate)) d = start(year + 1);
    return d;
  }

  int get daysUntilRamadan {
    if (isRamadan) return 0;
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    return _nextMonthStart(AppConstants.ramadanMonth).difference(todayDate).inDays;
  }

  int get ramadanDayNumber {
    if (!isRamadan) return 0;
    return today.hDay;
  }

  /// Days left in Ramadan after today, based on the real (adjusted) Shawwal 1.
  int get remainingRamadanDays {
    if (!isRamadan) return 0;
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    final eid = _nextMonthStart(10);
    return (eid.difference(todayDate).inDays - 1).clamp(0, 30);
  }

  /// Days until Eid Al-Fitr (Shawwal 1)
  int get daysUntilEid {
    if (isEidAlFitr) return 0;
    final now = DateTime.now();
    final todayDate = DateTime(now.year, now.month, now.day);
    return _nextMonthStart(10).difference(todayDate).inDays;
  }

  /// Check if today is Eid Al-Fitr (Shawwal 1)
  bool get isEidAlFitr => today.hMonth == 10 && today.hDay == 1;
  
  /// Check if today is Eid Al-Adha (Dhul Hijjah 10)
  bool get isEidAlAdha => today.hMonth == 12 && today.hDay == 10;

  // Check if it's the last third of the night (for Qiyam reminder)
  bool isLastThirdOfNight(DateTime fajrTime) {
    final now = DateTime.now();
    
    // Calculate last third of night
    // Night starts at Isha and ends at Fajr
    // We approximate: last third starts 2 hours before Fajr
    final lastThirdStart = fajrTime.subtract(const Duration(hours: 2));
    
    return now.isAfter(lastThirdStart) && now.isBefore(fajrTime);
  }
}
