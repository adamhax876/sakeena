import 'dart:ui';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'prayer_time_service.dart';
import 'native_audio_service.dart';
import '../constants/app_constants.dart';
import 'package:permission_handler/permission_handler.dart';

// Initialize notifications plugin for alarm callback
final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();

// Method channel for native audio service (used from background isolate)
const MethodChannel _nativeAudioChannel = MethodChannel('com.sakeena.sakeena/audio');

// Map muezzin IDs to raw resource names  
String _getMuezzinSoundName(String muezzinId) {
  switch (muezzinId) {
    case 'abdulbasit':
      return 'abdulbasit_adhan';
    case 'hosary':
      return 'hosary_adhan';
    case 'makkah':
      return 'makkah_adhan';
    case 'minshawi':
      return 'minshawi_adhan';
    case 'nasser':
      return 'nasser_adhan';
    case 'refaat':
      return 'refaat_adhan';
    default:
      return 'makkah_adhan';  // Default to Makkah
  }
}

/// Call native AdhanAudioService from background isolate
/// Uses BackgroundIsolateBinaryMessenger to communicate with MainActivity
Future<void> _playNativeAdhan(String muezzinId) async {
  try {
    // Ensure background isolate can communicate with native code
    final rootIsolateToken = RootIsolateToken.instance;
    if (rootIsolateToken != null) {
      BackgroundIsolateBinaryMessenger.ensureInitialized(rootIsolateToken);
    }
    
    // Call native audio service
    await _nativeAudioChannel.invokeMethod('playAdhan', {'muezzinId': muezzinId});
    debugPrint('Native adhan service started for: $muezzinId');
  } catch (e) {
    debugPrint('Error calling native adhan service: $e');
  }
}

/// Call native MorningBroadcast from background isolate
Future<void> _playNativeBroadcast() async {
  try {
    final rootIsolateToken = RootIsolateToken.instance;
    if (rootIsolateToken != null) {
      BackgroundIsolateBinaryMessenger.ensureInitialized(rootIsolateToken);
    }
    
    await _nativeAudioChannel.invokeMethod('playMorningBroadcast');
    debugPrint('Native morning broadcast service started');
  } catch (e) {
    debugPrint('Error calling native broadcast service: $e');
  }
}

/// Call native Pre-Maghrib Quran from background isolate
Future<void> _playNativePreMaghribQuran() async {
  try {
    final rootIsolateToken = RootIsolateToken.instance;
    if (rootIsolateToken != null) {
      BackgroundIsolateBinaryMessenger.ensureInitialized(rootIsolateToken);
    }
    
    await _nativeAudioChannel.invokeMethod('playPreMaghribQuran');
    debugPrint('Native pre-Maghrib Quran service started');
  } catch (e) {
    debugPrint('Error calling pre-Maghrib Quran service: $e');
  }
}

/// Call native Iftar Cannon from background isolate
Future<void> _playNativeIftarCannon() async {
  try {
    final rootIsolateToken = RootIsolateToken.instance;
    if (rootIsolateToken != null) {
      BackgroundIsolateBinaryMessenger.ensureInitialized(rootIsolateToken);
    }
    
    await _nativeAudioChannel.invokeMethod('playIftarCannon');
    debugPrint('Native iftar cannon service started');
  } catch (e) {
    debugPrint('Error calling iftar cannon service: $e');
  }
}

// Callback for 7 AM morning broadcast - plays audio via native service
@pragma('vm:entry-point')
void broadcast7AMCallback() async {
  debugPrint('7 AM broadcast callback triggered!');
  
  // Check if morning broadcast is enabled
  final prefs = await SharedPreferences.getInstance();
  final isEnabled = prefs.getBool('morning_broadcast_enabled') ?? true;
  
  if (!isEnabled) {
    debugPrint('Morning broadcast is disabled, skipping...');
    // Still reschedule for tomorrow
    await AdhanAlarmService.instance.schedule7AMBroadcastAlarm();
    return;
  }
  
  // Initialize notifications in this isolate
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);
  await _notificationsPlugin.initialize(initSettings);
  
  // Show SILENT notification - audio will be played by native service
  const androidDetails = AndroidNotificationDetails(
    'quran_broadcast_channel_v6',
    'إذاعة القرآن الكريم',
    channelDescription: 'إذاعة القرآن الكريم صباحاً - الساعة السابعة',
    importance: Importance.max,
    priority: Priority.max,
    fullScreenIntent: true,
    playSound: false,  // SILENT - native service will play audio
    enableVibration: true,
    category: AndroidNotificationCategory.alarm,
    visibility: NotificationVisibility.public,
    autoCancel: false,
    ongoing: true,
    actions: <AndroidNotificationAction>[
      AndroidNotificationAction(
        'stop_broadcast',
        'إيقاف',
        showsUserInterface: false,
        cancelNotification: true,
      ),
    ],
  );

  const details = NotificationDetails(android: androidDetails);

  await _notificationsPlugin.show(
    700,
    'إذاعة القرآن الكريم 📻',
    'الساعة السابعة صباحاً - صوت الشيخ محمد رفعت',
    details,
    payload: 'morning_broadcast',
  );
  
  // Start native audio service for uninterruptible playback
  await _playNativeBroadcast();
  
  debugPrint('7 AM broadcast notification shown + native audio started');
  
  // Reschedule for tomorrow
  await AdhanAlarmService.instance.schedule7AMBroadcastAlarm();
}


// Top-level function for alarm callback - plays audio via native service
@pragma('vm:entry-point')
void adhanAlarmCallback() async {
  debugPrint('Adhan alarm callback triggered!');
  
  // Get saved muezzin preference
  final prefs = await SharedPreferences.getInstance();
  final muezzinId = prefs.getString('selected_muezzin') ?? 'refaat';
  
  debugPrint('Using muezzin: $muezzinId');
  
  // Initialize notifications in this isolate
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);
  await _notificationsPlugin.initialize(initSettings);
  
  // Show SILENT notification - native service will play audio
  const androidDetails = AndroidNotificationDetails(
    'adhan_alarm_channel_v6',
    'الأذان',
    channelDescription: 'إشعار الأذان - يظهر عند حلول وقت الصلاة',
    importance: Importance.max,
    priority: Priority.max,
    fullScreenIntent: true,
    playSound: false,  // SILENT - native service will play audio
    enableVibration: true,
    category: AndroidNotificationCategory.alarm,
    visibility: NotificationVisibility.public,
    autoCancel: false,
    ongoing: true,
    timeoutAfter: 300000,  // 5 minutes timeout
    actions: <AndroidNotificationAction>[
      const AndroidNotificationAction(
        'stop_adhan',
        'إيقاف الأذان',
        showsUserInterface: false,
        cancelNotification: true,
      ),
    ],
  );

  const details = NotificationDetails(android: androidDetails);

  await _notificationsPlugin.show(
    500,  // Notification ID for adhan
    'حان وقت الصلاة 🕌',
    'حي على الصلاة - حي على الفلاح',
    details,
    payload: 'adhan_notification',
  );
  
  // Start native audio service for uninterruptible playback
  await _playNativeAdhan(muezzinId);
  
  debugPrint('Adhan notification shown + native audio started');
}

class AdhanAlarmService {
  static final AdhanAlarmService _instance = AdhanAlarmService._();
  static AdhanAlarmService get instance => _instance;
  
  AdhanAlarmService._();
  
  bool _isInitialized = false;
  
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    await AndroidAlarmManager.initialize();
    _isInitialized = true;
    debugPrint('AdhanAlarmService initialized');
  }
  
  /// Schedule adhan alarms for all prayer times
  Future<void> scheduleAllAdhanAlarms() async {
    if (!_isInitialized) {
      await initialize();
    }
    
    // Cancel existing alarms
    await cancelAllAlarms();
    
    final prayerService = PrayerTimeService.instance;
    final prayers = prayerService.getAllPrayerTimes();
    
    int alarmId = 100;  // Start from 100 to avoid conflict with other notifications
    int scheduledCount = 0;
    
    for (final entry in prayers.entries) {
      // Skip sunrise - no adhan for sunrise
      if (entry.key == 'sunrise') continue;
      
      final prayerTime = entry.value;
      if (prayerTime == null) continue;
      
      // Only schedule if prayer time is in the future
      if (prayerTime.isAfter(DateTime.now())) {
        await _scheduleAdhanAlarm(
          id: alarmId++,
          prayerName: entry.key,
          prayerTime: prayerTime,
        );
        scheduledCount++;
      }
    }
    
    debugPrint('Scheduled $scheduledCount adhan alarms');
  }
  
  /// Schedule a test alarm for 1 minute from now (for testing)
  Future<void> scheduleTestAlarm() async {
    if (!_isInitialized) {
      await initialize();
    }
    
    final testTime = DateTime.now().add(const Duration(minutes: 1));
    debugPrint('Scheduling TEST adhan alarm for $testTime');
    
    // Same native path as the real adhan, so the test button exercises exactly
    // what will play at prayer time.
    await AndroidAlarmManager.cancel(999);
    await NativeAudioService.instance.scheduleAdhanAlarm(testTime, 999);
    
    debugPrint('Test alarm scheduled for 1 minute from now');
  }
  


  Future<void> _scheduleAdhanAlarm({
    required int id,
    required String prayerName,
    required DateTime prayerTime,
  }) async {
    final prayerNameAr = AppConstants.prayerNamesAr[prayerName] ?? prayerName;
    debugPrint('Scheduling adhan for $prayerNameAr at $prayerTime (ID: $id)');
    
    try {
      // Check for exact alarm permission on Android 12+
      if (await Permission.scheduleExactAlarm.isDenied) {
        debugPrint('Warning: Exact alarm permission not granted. Alarm may be inexact.');
      }

      // Arm through the native receiver, not the Dart callback: the plugin's
      // callback needs the Flutter engine to start, and realme UI / MIUI
      // force-stop the app when it is swiped away, so the engine never starts
      // and the adhan never plays. The native path is a manifest-declared
      // BroadcastReceiver, which the OS delivers without the process running.
      await AndroidAlarmManager.cancel(id);
      final armed = await NativeAudioService.instance.scheduleAdhanAlarm(prayerTime, id);
      if (!armed) {
        debugPrint('Error: native adhan alarm $id for $prayerNameAr was not armed');
      }
    } catch (e) {
      debugPrint('Error scheduling alarm for $prayerName: $e');
    }
  }
  
  Future<void> cancelAllAlarms() async {
    // Cancel alarms 100-115 (we never schedule more than 6 daily prayers + buffer)
    for (int i = 100; i < 115; i++) {
      await AndroidAlarmManager.cancel(i);
    }
    // Cancel test alarm too
    await AndroidAlarmManager.cancel(999);
    // Cancel 7AM broadcast alarm
    await AndroidAlarmManager.cancel(700);
    debugPrint('Cancelled all adhan alarms');
  }
  
  /// Schedule 7 AM morning broadcast alarm
  Future<void> schedule7AMBroadcastAlarm() async {
    if (!_isInitialized) {
      await initialize();
    }
    
    final now = DateTime.now();
    var broadcastTime = DateTime(
      now.year,
      now.month,
      now.day,
      7,  // 7 AM
      0,
    );
    
    // If 7 AM already passed today, schedule for tomorrow
    if (broadcastTime.isBefore(now)) {
      broadcastTime = broadcastTime.add(const Duration(days: 1));
    }
    
    debugPrint('Scheduling 7 AM broadcast alarm for $broadcastTime');
    
    try {
      await AndroidAlarmManager.oneShotAt(
        broadcastTime,
        700,
        broadcast7AMCallback,
        exact: true,
        wakeup: true,
        allowWhileIdle: true,
        rescheduleOnReboot: true,
      );
    } catch (e) {
      debugPrint('Error scheduling 7AM broadcast: $e');
    }
  }

  /// Schedule Last Third of Night / Tahajjud reminder (2 hours before Fajr)
  /// In Ramadan: Shows as "صلاة التهجد" (Tahajjud)
  /// Outside Ramadan: Shows as "قيام الليل" (Qiyam)
  Future<void> scheduleLastThirdAlarm(DateTime fajrTime, {bool isRamadan = false}) async {
    if (!_isInitialized) {
      await initialize();
    }
    
    // Save Ramadan state for the callback to read
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('last_third_is_ramadan', isRamadan);
    
    final lastThirdTime = fajrTime.subtract(const Duration(hours: 2));
    
    if (lastThirdTime.isAfter(DateTime.now())) {
      debugPrint('Scheduling ${isRamadan ? "Tahajjud" : "Last Third"} alarm for $lastThirdTime');
      
      try {
        await NativeAudioService.instance.cancelAlarm(710);
        await NativeAudioService.instance.scheduleReminder(
          lastThirdTime,
          710,
          title: isRamadan ? 'صلاة التهجد 🌙' : 'الثلث الأخير من الليل 🌃',
          body: isRamadan
              ? 'حان وقت صلاة التهجد - قم فصلّ'
              : 'وقت استجابة الدعاء وقيام الليل',
          repeatDays: 1,
        );
      } catch (e) {
        debugPrint('Error scheduling Last Third alarm: $e');
      }
    }
  }

  /// Schedule Kahf reminder (Friday 9 AM)
  Future<void> scheduleKahfAlarm() async {
    if (!_isInitialized) {
      await initialize();
    }
    
    final now = DateTime.now();
    int daysUntilFriday = DateTime.friday - now.weekday;
    if (daysUntilFriday <= 0) daysUntilFriday += 7;
    
    // If it's Friday before 9 AM, don't add 7 days
    if (now.weekday == DateTime.friday && now.hour < 9) {
      daysUntilFriday = 0;
    }
    
    var fridayMorning = now.add(Duration(days: daysUntilFriday));
    fridayMorning = DateTime(fridayMorning.year, fridayMorning.month, fridayMorning.day, 9, 0);
    
    debugPrint('Scheduling Kahf alarm for $fridayMorning');
    
    try {
      await NativeAudioService.instance.cancelAlarm(720);
      await NativeAudioService.instance.scheduleReminder(
        fridayMorning,
        720,
        title: 'تذكير سورة الكهف 📖',
        body: 'ليلة الجمعة - لا تنسَ قراءة سورة الكهف',
        repeatDays: 7,
      );
    } catch (e) {
      debugPrint('Error scheduling Kahf alarm: $e');
    }
  }

  /// Schedule Monday fasting reminder (Sunday 8 PM)
  Future<void> scheduleMondayFastingAlarm() async {
    if (!_isInitialized) {
      await initialize();
    }
    
    final now = DateTime.now();
    int daysUntilSunday = DateTime.sunday - now.weekday;
    if (daysUntilSunday <= 0) daysUntilSunday += 7;
    
    var sundayEvening = now.add(Duration(days: daysUntilSunday));
    sundayEvening = DateTime(sundayEvening.year, sundayEvening.month, sundayEvening.day, 20, 0);
    
    debugPrint('Scheduling Monday fasting alarm for $sundayEvening');
    
    try {
      await NativeAudioService.instance.cancelAlarm(730);
      await NativeAudioService.instance.scheduleReminder(
        sundayEvening,
        730,
        title: 'تذكير صيام السنة 🌙',
        body: 'غداً الإثنين - يوم صيام السنة',
        repeatDays: 7,
      );
    } catch (e) {
      debugPrint('Error scheduling Monday fasting alarm: $e');
    }
  }

  /// Schedule Thursday fasting reminder (Wednesday 8 PM)
  Future<void> scheduleThursdayFastingAlarm() async {
    if (!_isInitialized) {
      await initialize();
    }
    
    final now = DateTime.now();
    int daysUntilWednesday = DateTime.wednesday - now.weekday;
    if (daysUntilWednesday <= 0) daysUntilWednesday += 7;
    
    var wednesdayEvening = now.add(Duration(days: daysUntilWednesday));
    wednesdayEvening = DateTime(wednesdayEvening.year, wednesdayEvening.month, wednesdayEvening.day, 20, 0);
    
    debugPrint('Scheduling Thursday fasting alarm for $wednesdayEvening');
    
    try {
      await NativeAudioService.instance.cancelAlarm(740);
      await NativeAudioService.instance.scheduleReminder(
        wednesdayEvening,
        740,
        title: 'تذكير صيام السنة 🌙',
        body: 'غداً الخميس - يوم صيام السنة',
        repeatDays: 7,
      );
    } catch (e) {
      debugPrint('Error scheduling Thursday fasting alarm: $e');
    }
  }

  /// Schedule Azkar reminders for all prayers (25 minutes after each prayer)
  Future<void> scheduleAzkarAlarms() async {
    if (!_isInitialized) {
      await initialize();
    }
    
    final prayerService = PrayerTimeService.instance;
    final prayers = prayerService.getAllPrayerTimes();
    
    int baseId = 750; // Azkar alarm IDs start from 750
    
    for (final entry in prayers.entries) {
      if (entry.key == 'sunrise') continue;
      
      final prayerTime = entry.value;
      if (prayerTime == null) continue;
      
      // Schedule 25 minutes after prayer
      final reminderTime = prayerTime.add(const Duration(minutes: 25));
      
      if (reminderTime.isAfter(DateTime.now())) {
        debugPrint('Scheduling Azkar alarm for ${entry.key} at $reminderTime');
        
        try {
          final alarmId = baseId++;
          await NativeAudioService.instance.cancelAlarm(alarmId);
          await NativeAudioService.instance.scheduleReminder(
            reminderTime,
            alarmId,
            title: 'أذكار ما بعد الصلاة 📿',
            body: 'لا تنس قراءة الأذكار - تقبل الله طاعتكم',
            repeatDays: 1,
          );
        } catch (e) {
          debugPrint('Error scheduling Azkar alarm for ${entry.key}: $e');
        }
      }
    }
  }

  /// Schedule Pre-Maghrib Quran (44 minutes before Maghrib) - Ramadan only
  Future<void> schedulePreMaghribQuranAlarm(DateTime maghribTime) async {
    if (!_isInitialized) {
      await initialize();
    }
    
    final quranTime = maghribTime.subtract(const Duration(minutes: 44));
    
    if (quranTime.isAfter(DateTime.now())) {
      debugPrint('Scheduling Pre-Maghrib Quran alarm for $quranTime');
      
      try {
        await AndroidAlarmManager.oneShotAt(
          quranTime,
          760, // Unique ID for Pre-Maghrib Quran
          preMaghribQuranCallback,
          exact: true,
          wakeup: true,
          allowWhileIdle: true,
          rescheduleOnReboot: true,
        );
      } catch (e) {
        debugPrint('Error scheduling Pre-Maghrib Quran alarm: $e');
      }
    }
  }

  /// Schedule Iftar Cannon (10 seconds before Maghrib) - Ramadan only
  Future<void> scheduleIftarCannonAlarm(DateTime maghribTime) async {
    if (!_isInitialized) {
      await initialize();
    }
    
    final cannonTime = maghribTime.subtract(const Duration(seconds: 10));
    
    if (cannonTime.isAfter(DateTime.now())) {
      debugPrint('Scheduling Iftar Cannon alarm for $cannonTime');
      
      try {
        await AndroidAlarmManager.oneShotAt(
          cannonTime,
          761, // Unique ID for Iftar Cannon
          iftarCannonCallback,
          exact: true,
          wakeup: true,
          allowWhileIdle: true,
          rescheduleOnReboot: true,
        );
      } catch (e) {
        debugPrint('Error scheduling Iftar Cannon alarm: $e');
      }
    }
  }
}

// Callback for Last Third of Night
@pragma('vm:entry-point')
void lastThirdCallback() async {
  debugPrint('Last Third alarm triggered!');
  
  final prefs = await SharedPreferences.getInstance();
  final isEnabled = prefs.getBool('last_third_reminder') ?? true; // Default TRUE
  final isRamadan = prefs.getBool('last_third_is_ramadan') ?? false;
  
  if (!isEnabled) {
    // Still reschedule even if disabled, so it can work when enabled
    await _rescheduleLastThirdForTomorrow();
    return;
  }
  
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);
  await _notificationsPlugin.initialize(initSettings);
  
  const androidDetails = AndroidNotificationDetails(
    'reminder_channel',
    'التذكيرات',
    channelDescription: 'تذكيرات دينية',
    importance: Importance.max,
    priority: Priority.max,
    fullScreenIntent: true,
    enableVibration: true,
    category: AndroidNotificationCategory.reminder,
    visibility: NotificationVisibility.public,
  );

  const details = NotificationDetails(android: androidDetails);

  // Show different message based on Ramadan status
  final title = isRamadan ? 'صلاة التهجد 🌙' : 'الثلث الأخير من الليل 🌃';
  final body = isRamadan 
      ? 'حان وقت صلاة التهجد - قم فصلّ' 
      : 'وقت استجابة الدعاء وقيام الليل';

  await _notificationsPlugin.show(
    710,
    title,
    body,
    details,
    payload: isRamadan ? 'tahajjud' : 'last_third',
  );
  
  // Reschedule for tomorrow
  await _rescheduleLastThirdForTomorrow();
}


/// Reschedule Last Third alarm for tomorrow (called from callback)
Future<void> _rescheduleLastThirdForTomorrow() async {
  try {
    // Get tomorrow's Fajr time (approximate: 5 AM as default)
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final approximateFajr = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 5, 0);
    final lastThirdTime = approximateFajr.subtract(const Duration(hours: 2));
    
    await AndroidAlarmManager.oneShotAt(
      lastThirdTime,
      710,
      lastThirdCallback,
      exact: true,
      wakeup: true,
      allowWhileIdle: true,
      rescheduleOnReboot: true,
    );
    debugPrint('Rescheduled Last Third alarm for $lastThirdTime');
  } catch (e) {
    debugPrint('Error rescheduling Last Third alarm: $e');
  }
}

// Callback for Kahf reminder
@pragma('vm:entry-point')
void kahfCallback() async {
  debugPrint('Kahf alarm triggered!');
  
  final prefs = await SharedPreferences.getInstance();
  final isEnabled = prefs.getBool('kahf_reminder') ?? true;
  
  if (!isEnabled) {
    await AdhanAlarmService.instance.scheduleKahfAlarm();
    return;
  }
  
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);
  await _notificationsPlugin.initialize(initSettings);
  
  const androidDetails = AndroidNotificationDetails(
    'reminder_channel',
    'التذكيرات',
    channelDescription: 'تذكيرات دينية',
    importance: Importance.max,
    priority: Priority.max,
    fullScreenIntent: true,
    enableVibration: true,
    category: AndroidNotificationCategory.reminder,
    visibility: NotificationVisibility.public,
  );

  const details = NotificationDetails(android: androidDetails);

  await _notificationsPlugin.show(
    720,
    'تذكير سورة الكهف 📖',
    'ليلة الجمعة - لا تنسَ قراءة سورة الكهف',
    details,
    payload: 'kahf_reminder',
  );
  
  // Reschedule for next week
  await AdhanAlarmService.instance.scheduleKahfAlarm();
}

// Callback for Monday fasting
@pragma('vm:entry-point')
void mondayFastingCallback() async {
  debugPrint('Monday fasting alarm triggered!');
  
  final prefs = await SharedPreferences.getInstance();
  final isEnabled = prefs.getBool('monday_fasting_reminder') ?? true;
  
  if (!isEnabled) {
    await AdhanAlarmService.instance.scheduleMondayFastingAlarm();
    return;
  }
  
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);
  await _notificationsPlugin.initialize(initSettings);
  
  const androidDetails = AndroidNotificationDetails(
    'reminder_channel',
    'التذكيرات',
    channelDescription: 'تذكيرات دينية',
    importance: Importance.max,
    priority: Priority.max,
    fullScreenIntent: true,
    enableVibration: true,
    category: AndroidNotificationCategory.reminder,
    visibility: NotificationVisibility.public,
  );

  const details = NotificationDetails(android: androidDetails);

  await _notificationsPlugin.show(
    730,
    'تذكير صيام السنة 🌙',
    'غداً الإثنين - يوم صيام السنة',
    details,
    payload: 'monday_fasting',
  );
  
  // Reschedule for next week
  await AdhanAlarmService.instance.scheduleMondayFastingAlarm();
}

// Callback for Thursday fasting
@pragma('vm:entry-point')
void thursdayFastingCallback() async {
  debugPrint('Thursday fasting alarm triggered!');
  
  final prefs = await SharedPreferences.getInstance();
  final isEnabled = prefs.getBool('thursday_fasting_reminder') ?? true;
  
  if (!isEnabled) {
    await AdhanAlarmService.instance.scheduleThursdayFastingAlarm();
    return;
  }
  
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);
  await _notificationsPlugin.initialize(initSettings);
  
  const androidDetails = AndroidNotificationDetails(
    'reminder_channel',
    'التذكيرات',
    channelDescription: 'تذكيرات دينية',
    importance: Importance.max,
    priority: Priority.max,
    fullScreenIntent: true,
    enableVibration: true,
    category: AndroidNotificationCategory.reminder,
    visibility: NotificationVisibility.public,
  );

  const details = NotificationDetails(android: androidDetails);

  await _notificationsPlugin.show(
    740,
    'تذكير صيام السنة 🌙',
    'غداً الخميس - يوم صيام السنة',
    details,
    payload: 'thursday_fasting',
  );
  
  // Reschedule for next week
  await AdhanAlarmService.instance.scheduleThursdayFastingAlarm();
}

// Callback for Azkar after prayer
@pragma('vm:entry-point')
void azkarCallback() async {
  debugPrint('Azkar reminder alarm triggered!');
  
  final prefs = await SharedPreferences.getInstance();
  final isEnabled = prefs.getBool('azkar_after_prayer') ?? true;
  
  if (!isEnabled) return;
  
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);
  await _notificationsPlugin.initialize(initSettings);
  
  const androidDetails = AndroidNotificationDetails(
    'reminder_channel',
    'التذكيرات',
    channelDescription: 'تذكيرات دينية',
    importance: Importance.max,
    priority: Priority.max,
    fullScreenIntent: true,
    enableVibration: true,
    category: AndroidNotificationCategory.reminder,
    visibility: NotificationVisibility.public,
  );

  const details = NotificationDetails(android: androidDetails);

  await _notificationsPlugin.show(
    750,
    'أذكار ما بعد الصلاة 📿',
    'لا تنس قراءة الأذكار - تقبل الله طاعتكم',
    details,
    payload: 'azkar_reminder',
  );
}

// Callback for Pre-Maghrib Quran (44 minutes before Maghrib) - Ramadan only
@pragma('vm:entry-point')
void preMaghribQuranCallback() async {
  debugPrint('Pre-Maghrib Quran alarm triggered!');
  
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);
  await _notificationsPlugin.initialize(initSettings);
  
  const androidDetails = AndroidNotificationDetails(
    'ramadan_channel',
    'رمضان',
    channelDescription: 'إشعارات رمضان',
    importance: Importance.max,
    priority: Priority.max,
    fullScreenIntent: true,
    playSound: false, // SILENT - native service will play audio
    enableVibration: true,
    category: AndroidNotificationCategory.alarm,
    visibility: NotificationVisibility.public,
    autoCancel: false,
    ongoing: true,
    actions: <AndroidNotificationAction>[
      AndroidNotificationAction(
        'stop_quran',
        'إيقاف',
        showsUserInterface: false,
        cancelNotification: true,
      ),
    ],
  );

  const details = NotificationDetails(android: androidDetails);

  await _notificationsPlugin.show(
    760,
    'قرآن قبل المغرب 🎙️',
    'تلاوة للشيخ محمد رفعت - استعداداً للإفطار',
    details,
    payload: 'pre_maghrib_quran',
  );
  
  // Start native audio service for uninterruptible playback
  await _playNativePreMaghribQuran();
  
  debugPrint('Pre-Maghrib Quran notification shown + native audio started');
}

// Callback for Iftar Cannon (10 seconds before Maghrib) - Ramadan only
@pragma('vm:entry-point')
void iftarCannonCallback() async {
  debugPrint('Iftar Cannon alarm triggered!');
  
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);
  await _notificationsPlugin.initialize(initSettings);
  
  const androidDetails = AndroidNotificationDetails(
    'ramadan_channel',
    'رمضان',
    channelDescription: 'إشعارات رمضان',
    importance: Importance.max,
    priority: Priority.max,
    fullScreenIntent: true,
    playSound: false, // SILENT - native service will play audio
    enableVibration: true,
    category: AndroidNotificationCategory.alarm,
    visibility: NotificationVisibility.public,
  );

  const details = NotificationDetails(android: androidDetails);

  await _notificationsPlugin.show(
    761,
    'مدفع الإفطار! 💥',
    'مدفع الإفطاااار اضرب!',
    details,
    payload: 'iftar_cannon',
  );
  
  // Start native audio service for uninterruptible playback
  await _playNativeIftarCannon();
  
  debugPrint('Iftar Cannon notification shown + native audio started');
}
