import 'package:hijri/hijri_calendar.dart';
import 'package:flutter/foundation.dart';
import '../constants/app_constants.dart';
import '../utils/arabic_digits.dart';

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

  String get hijriDateFormatted {
    final hijri = today;
    final monthName = AppConstants.hijriMonthsAr[hijri.hMonth - 1];
    return arabicDigits('${hijri.hDay} $monthName ${hijri.hYear}');
  }

  String get gregorianDateFormatted {
    final now = DateTime.now();
    final months = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
    ];
    return arabicDigits('${now.day} ${months[now.month - 1]} ${now.year}');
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

  int get daysUntilRamadan {
    if (isRamadan) return 0;
    
    final currentMonth = today.hMonth;
    final currentDay = today.hDay;
    
    if (currentMonth < AppConstants.ramadanMonth) {
      // Calculate days remaining
      int days = 0;
      for (int m = currentMonth; m < AppConstants.ramadanMonth; m++) {
        days += _daysInHijriMonth(m);
      }
      days -= currentDay;
      return days;
    } else {
      // Ramadan has passed this year, calculate for next year
      int days = 0;
      // Remaining days in current month
      days += _daysInHijriMonth(currentMonth) - currentDay;
      // Full months until end of year
      for (int m = currentMonth + 1; m <= 12; m++) {
        days += _daysInHijriMonth(m);
      }
      // Months from start of year until Ramadan
      for (int m = 1; m < AppConstants.ramadanMonth; m++) {
        days += _daysInHijriMonth(m);
      }
      return days;
    }
  }

  int _daysInHijriMonth(int month) {
    // Approximate: odd months have 30 days, even months have 29 days
    return month % 2 == 1 ? 30 : 29;
  }

  int get ramadanDayNumber {
    if (!isRamadan) return 0;
    return today.hDay;
  }

  int get remainingRamadanDays {
    if (!isRamadan) return 0;
    return 30 - today.hDay; // Ramadan has 29 or 30 days
  }

  /// Days until Eid Al-Fitr (Shawwal 1)
  int get daysUntilEid {
    final currentMonth = today.hMonth;
    final currentDay = today.hDay;
    
    // Shawwal is month 10
    const shawwalMonth = 10;
    
    if (currentMonth == shawwalMonth && currentDay == 1) {
      return 0; // It's Eid day!
    }
    
    if (isRamadan) {
      // During Ramadan, count remaining days
      return remainingRamadanDays + 1; // +1 for Eid day (Shawwal 1)
    }
    
    // Before Ramadan, return days until Ramadan + 30 days of Ramadan
    if (currentMonth < AppConstants.ramadanMonth) {
      return daysUntilRamadan + 30;
    }
    
    // After Shawwal, calculate for next year
    return daysUntilRamadan + 30;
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
