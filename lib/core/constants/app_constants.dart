class AppConstants {
  // App Info
  static const String appName = 'سكينة';
  static const String appNameEn = 'Sakeena';
  static const String appVersion = '1.0.0';
  
  // Morning Broadcast Time (Fixed at 7 AM)
  static const int morningBroadcastHour = 7;
  static const int morningBroadcastMinute = 0;
  
  // Pre-Maghrib Quran Duration (44 minutes before Maghrib)
  static const int preMaghribQuranMinutes = 44;
  
  // Iftar Cannon Duration (seconds before Adhan)
  static const int iftarCannonSecondsBeforeAdhan = 10;
  
  // Adhan Duration (Sheikh Mohamed Refaat)
  static const int adhanDurationSeconds = 260; // 4 minutes 20 seconds
  
  // Prayer Names
  static const Map<String, String> prayerNamesAr = {
    'fajr': 'الفجر',
    'sunrise': 'الشروق',
    'dhuhr': 'الظهر',
    'asr': 'العصر',
    'maghrib': 'المغرب',
    'isha': 'العشاء',
  };
  
  static const Map<String, String> prayerNamesEn = {
    'fajr': 'Fajr',
    'sunrise': 'Sunrise',
    'dhuhr': 'Dhuhr',
    'asr': 'Asr',
    'maghrib': 'Maghrib',
    'isha': 'Isha',
  };
  
  // Day Names
  static const Map<int, String> dayNamesAr = {
    1: 'الإثنين',
    2: 'الثلاثاء',
    3: 'الأربعاء',
    4: 'الخميس',
    5: 'الجمعة',
    6: 'السبت',
    7: 'الأحد',
  };
  
  // Hijri Month Names
  static const List<String> hijriMonthsAr = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];
  
  // Ramadan Month Number in Hijri Calendar
  static const int ramadanMonth = 9;
  
  // White Days (Ayyam Al-Beed)
  static const List<int> whiteDays = [13, 14, 15];
  
  // Default Muezzins
  static const List<Map<String, String>> defaultMuezzins = [
    {'id': 'refaat', 'name': 'الشيخ محمد رفعت', 'file': 'refaat_adhan.m4a'},
    {'id': 'nasser', 'name': 'الشيخ ناصر القطامي', 'file': 'nasser_adhan.mp3'},
    {'id': 'minshawi', 'name': 'الشيخ محمد صديق المنشاوي', 'file': 'minshawi_adhan.m4a'},
    {'id': 'hosary', 'name': 'الشيخ محمود خليل الحصري', 'file': 'hosary_adhan.m4a'},
    {'id': 'abdulbasit', 'name': 'الشيخ عبد الباسط عبد الصمد', 'file': 'abdulbasit_adhan.m4a'},
    {'id': 'makkah', 'name': 'أذان مكة المكرمة', 'file': 'makkah_adhan.m4a'},
    {'id': 'sabah', 'name': 'صباح فخري', 'file': 'sabah_adhan.mp3'},
    {'id': 'aaqib', 'name': 'عاقب عزيز', 'file': 'aaqib_adhan.mp3'},
  ];
  
  // Asset Paths
  static const String audioPath = 'assets/audio';
  static const String muezzinsPath = 'assets/audio/muezzins';
  static const String refaatPath = 'assets/audio/refaat';
  static const String imagesPath = 'assets/images';
  
  // Audio File Names
  static const String morningBroadcastFile = 'morning_broadcast.m4a';
  static const String preMaghribQuranFile = 'pre_maghrib_quran.m4a';
  static const String iftarCannonFile = 'iftar_cannon.m4a';
  static const String refaatAdhanFile = 'refaat_adhan.m4a';
  
  // Notification Channel IDs
  static const String adhanChannelId = 'adhan_channel';
  static const String reminderChannelId = 'reminder_channel';
  static const String ramadanChannelId = 'ramadan_channel';
  
  // Shared Preferences Keys
  static const String keySelectedMuezzin = 'selected_muezzin';
  static const String keyMorningBroadcastEnabled = 'morning_broadcast_enabled';
  static const String keyDarkMode = 'dark_mode';
  static const String keyRamadanMode = 'ramadan_mode';
  static const String keyAutoRamadanMode = 'auto_ramadan_mode';
  static const String keyMondayFastingReminder = 'monday_fasting_reminder';
  static const String keyThursdayFastingReminder = 'thursday_fasting_reminder';
  static const String keyWhiteDaysReminder = 'white_days_reminder';
  static const String keyKahfReminder = 'kahf_reminder';
  static const String keyLastThirdReminder = 'last_third_reminder';
  static const String keyAzkarAfterPrayer = 'azkar_after_prayer';
  static const String keyLatitude = 'latitude';
  static const String keyLongitude = 'longitude';
  static const String keyCityName = 'city_name';
  static const String keyCountryName = 'country_name';
  static const String keyCalculationMethod = 'calculation_method';
  static const String keySelectedTheme = 'selected_theme';

  // Fallback location used when no device fix arrives (Cairo), so the prayer
  // times screen always has times to show instead of an endless spinner.
  static const double fallbackLatitude = 30.0444;
  static const double fallbackLongitude = 31.2357;
  static const String fallbackCityName = 'القاهرة';
}
