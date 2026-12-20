import 'dart:typed_data';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../constants/app_constants.dart';
import 'prayer_time_service.dart';
import 'hijri_service.dart';
import 'settings_provider.dart';
import 'audio_service.dart';

class NotificationService {
  static NotificationService? _instance;
  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  NotificationService._();

  static NotificationService get instance {
    _instance ??= NotificationService._();
    return _instance!;
  }

  Future<void> initialize() async {
    if (_isInitialized) return;

    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Request notification permission explicitly for Android 13+
    final androidPlugin = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      debugPrint('NotificationService: Requested notification permission');
    }

    _isInitialized = true;
    debugPrint('NotificationService: Initialized successfully');
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Handle notification tap
    final payload = response.payload;
    if (payload != null) {
      if (payload.startsWith('adhan_')) {
        // Play adhan
        final muezzin = payload.replaceFirst('adhan_', '');
        AudioService.instance.playAdhan(muezzin);
      } else if (payload == 'morning_broadcast') {
        AudioService.instance.playMorningBroadcast();
      } else if (payload == 'pre_maghrib_quran') {
        AudioService.instance.playPreMaghribQuran();
      } else if (payload == 'iftar_cannon') {
        AudioService.instance.playIftarCannon();
      } else if (payload == 'stop_adhan') {
        AudioService.instance.stop();
      }
    }
  }

  // Schedule Adhan notifications for all prayers
  Future<void> scheduleAdhanNotifications(SettingsProvider settings) async {
    // Disabled: Adhan is now handled by AdhanAlarmService using AndroidAlarmManager for better reliability
    // and exact timing.
    return;

    /*
    await cancelAllNotifications();

    final prayerService = PrayerTimeService.instance;
    final prayers = prayerService.getAllPrayerTimes();

    int notificationId = 0;
    
    for (final entry in prayers.entries) {
      if (entry.value != null && entry.key != 'sunrise') {
        await _scheduleNotification(
          id: notificationId++,
          title: 'حان وقت صلاة ${AppConstants.prayerNamesAr[entry.key]}',
          body: 'حي على الصلاة 🕌',
          scheduledTime: entry.value!,
          channelId: AppConstants.adhanChannelId,
          payload: 'adhan_${settings.selectedMuezzin}',
          isAdhan: true,
        );
      }
    }
    */
  }

  // Schedule Morning Broadcast (7 AM)
  Future<void> scheduleMorningBroadcast() async {
    final now = DateTime.now();
    var broadcastTime = DateTime(
      now.year,
      now.month,
      now.day,
      AppConstants.morningBroadcastHour,
      AppConstants.morningBroadcastMinute,
    );

    if (broadcastTime.isBefore(now)) {
      broadcastTime = broadcastTime.add(const Duration(days: 1));
    }

    await _scheduleNotification(
      id: 100,
      title: 'إذاعة القرآن الكريم 📻',
      body: 'الساعة السابعة صباحاً - صوت الشيخ محمد رفعت',
      scheduledTime: broadcastTime,
      channelId: AppConstants.ramadanChannelId,
      payload: 'morning_broadcast',
    );
  }

  /// Schedule the two Ramadan alerts (Quran before Maghrib, iftar cannon) for
  /// the next [days] days, not just today. The old single-day version only
  /// fired on a day the app happened to be opened, so a user who did not open
  /// the app that morning got no cannon and no pre-Maghrib Quran.
  Future<void> scheduleRamadanAlertsAhead({int days = 7}) async {
    final now = DateTime.now();
    for (var i = 0; i < days; i++) {
      final day = now.add(Duration(days: i));
      final hijriDay = HijriService.instance.hijriOn(day);
      if (hijriDay.hMonth != AppConstants.ramadanMonth) continue;

      final times = PrayerTimeService.instance.timesFor(day);
      final maghrib = times?.maghrib;
      if (maghrib == null) continue;

      final quranTime = maghrib.subtract(
        Duration(minutes: AppConstants.preMaghribQuranMinutes),
      );
      if (quranTime.isAfter(now)) {
        await _scheduleNotification(
          id: 1100 + i * 2,
          title: 'قرآن قبل المغرب 🎙️',
          body: 'تلاوة للشيخ محمد رفعت',
          scheduledTime: quranTime,
          channelId: AppConstants.ramadanChannelId,
          payload: 'pre_maghrib_quran',
        );
      }

      final cannonTime = maghrib.subtract(
        Duration(seconds: AppConstants.iftarCannonSecondsBeforeAdhan),
      );
      if (cannonTime.isAfter(now)) {
        await _scheduleNotification(
          id: 1101 + i * 2,
          title: 'مدفع الإفطار! 💥',
          body: 'مدفع الإفطاااار اضرب!',
          scheduledTime: cannonTime,
          channelId: AppConstants.ramadanChannelId,
          payload: 'iftar_cannon',
        );
      }
    }
  }

  // Schedule Pre-Maghrib Quran (44 minutes before Maghrib) - Ramadan only
  Future<void> schedulePreMaghribQuran() async {
    final maghrib = PrayerTimeService.instance.maghrib;
    if (maghrib == null) return;

    final quranTime = maghrib.subtract(
      Duration(minutes: AppConstants.preMaghribQuranMinutes),
    );

    if (quranTime.isAfter(DateTime.now())) {
      await _scheduleNotification(
        id: 101,
        title: 'قرآن قبل المغرب 🎙️',
        body: 'تلاوة للشيخ محمد رفعت',
        scheduledTime: quranTime,
        channelId: AppConstants.ramadanChannelId,
        payload: 'pre_maghrib_quran',
      );
    }
  }

  // Schedule Iftar Cannon (10 seconds before Maghrib) - Ramadan only
  Future<void> scheduleIftarCannon() async {
    final maghrib = PrayerTimeService.instance.maghrib;
    if (maghrib == null) return;

    final cannonTime = maghrib.subtract(
      Duration(seconds: AppConstants.iftarCannonSecondsBeforeAdhan),
    );

    if (cannonTime.isAfter(DateTime.now())) {
      await _scheduleNotification(
        id: 102,
        title: 'مدفع الإفطار! 💥',
        body: 'مدفع الإفطاااار اضرب!',
        scheduledTime: cannonTime,
        channelId: AppConstants.ramadanChannelId,
        payload: 'iftar_cannon',
      );
    }
  }

  // Schedule Fasting Reminders (Monday & Thursday)
  Future<void> scheduleFastingReminders(SettingsProvider settings) async {
    final now = DateTime.now();
    
    // Monday fasting reminder (Sunday evening at 8 PM)
    if (settings.mondayFastingReminder) {
      var sundayEvening = _getNextWeekday(now, DateTime.sunday);
      sundayEvening = DateTime(sundayEvening.year, sundayEvening.month, sundayEvening.day, 20, 0);
      
      await _scheduleNotification(
        id: 200,
        title: 'تذكير صيام السنة 🌙',
        body: 'غداً الإثنين - يوم صيام السنة',
        scheduledTime: sundayEvening,
        channelId: AppConstants.reminderChannelId,
        payload: 'monday_fasting',
      );
    }

    // Thursday fasting reminder (Wednesday evening at 8 PM)
    if (settings.thursdayFastingReminder) {
      var wednesdayEvening = _getNextWeekday(now, DateTime.wednesday);
      wednesdayEvening = DateTime(wednesdayEvening.year, wednesdayEvening.month, wednesdayEvening.day, 20, 0);
      
      await _scheduleNotification(
        id: 201,
        title: 'تذكير صيام السنة 🌙',
        body: 'غداً الخميس - يوم صيام السنة',
        scheduledTime: wednesdayEvening,
        channelId: AppConstants.reminderChannelId,
        payload: 'thursday_fasting',
      );
    }
  }

  // Schedule White Days Reminder
  Future<void> scheduleWhiteDaysReminder() async {
    final hijri = HijriService.instance.today;
    
    // Check if tomorrow is a white day
    for (final day in AppConstants.whiteDays) {
      if (hijri.hDay == day - 1) {
        final now = DateTime.now();
        final reminderTime = DateTime(now.year, now.month, now.day, 20, 0);
        
        if (reminderTime.isAfter(now)) {
          await _scheduleNotification(
            id: 202,
            title: 'تذكير الأيام البيض ⚪',
            body: 'غداً يوم $day من الشهر الهجري - يوم من الأيام البيض',
            scheduledTime: reminderTime,
            channelId: AppConstants.reminderChannelId,
            payload: 'white_days',
          );
        }
        break;
      }
    }
  }

  // Schedule Surah Al-Kahf Reminder (Friday morning 9 AM)
  Future<void> scheduleKahfReminder() async {
    final now = DateTime.now();
    var fridayMorning = _getNextWeekday(now, DateTime.friday);
    fridayMorning = DateTime(fridayMorning.year, fridayMorning.month, fridayMorning.day, 9, 0);
    
    await _scheduleNotification(
      id: 203,
      title: 'تذكير سورة الكهف 📖',
      body: 'يوم الجمعة - لا تنسَ قراءة سورة الكهف',
      scheduledTime: fridayMorning,
      channelId: AppConstants.reminderChannelId,
      payload: 'kahf_reminder',
    );
  }

  // Schedule Last Third of Night Reminder
  Future<void> scheduleLastThirdReminder() async {
    final fajr = PrayerTimeService.instance.fajr;
    if (fajr == null) return;

    // Last third starts approximately 2 hours before Fajr
    final lastThirdTime = fajr.subtract(const Duration(hours: 2));
    
    if (lastThirdTime.isAfter(DateTime.now())) {
      await _scheduleNotification(
        id: 204,
        title: 'الثلث الأخير من الليل 🌃',
        body: 'وقت استجابة الدعاء وقيام الليل',
        scheduledTime: lastThirdTime,
        channelId: AppConstants.reminderChannelId,
        payload: 'last_third',
      );
    }
  }

  DateTime _getNextWeekday(DateTime from, int weekday) {
    int daysUntil = weekday - from.weekday;
    if (daysUntil <= 0) {
      daysUntil += 7;
    }
    return from.add(Duration(days: daysUntil));
  }

  Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    required String channelId,
    String? payload,
    bool isAdhan = false,
  }) async {
    if (scheduledTime.isBefore(DateTime.now())) return;

    // For adhan notifications, add stop action button
    final actions = isAdhan
        ? <AndroidNotificationAction>[
            const AndroidNotificationAction(
              'stop_adhan',
              'إيقاف الأذان',
              showsUserInterface: false,
            ),
          ]
        : <AndroidNotificationAction>[];

    final androidDetails = AndroidNotificationDetails(
      channelId,
      _getChannelName(channelId),
      channelDescription: _getChannelDescription(channelId),
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 500, 200, 500]),  // Vibration pattern
      fullScreenIntent: true,  // Always wake screen for all notifications
      category: isAdhan ? AndroidNotificationCategory.alarm : AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      actions: actions,
    );

    final iosDetails = const DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(scheduledTime, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }

  String _getChannelName(String channelId) {
    switch (channelId) {
      case AppConstants.adhanChannelId:
        return 'الأذان';
      case AppConstants.reminderChannelId:
        return 'التذكيرات';
      case AppConstants.ramadanChannelId:
        return 'رمضان';
      default:
        return 'إشعارات';
    }
  }

  String _getChannelDescription(String channelId) {
    switch (channelId) {
      case AppConstants.adhanChannelId:
        return 'إشعارات أوقات الصلاة والأذان';
      case AppConstants.reminderChannelId:
        return 'تذكيرات الصيام والأذكار';
      case AppConstants.ramadanChannelId:
        return 'إشعارات رمضان الخاصة';
      default:
        return 'إشعارات التطبيق';
    }
  }

  Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }

  Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }

  // Schedule all notifications based on settings
  Future<void> scheduleAllNotifications(SettingsProvider settings) async {
    await scheduleAdhanNotifications(settings);
    
    if (settings.morningBroadcastEnabled) {
      await scheduleMorningBroadcast();
    }

    // Use Hijri Date for Ramadan special features (Strictly Ramadan only)
    if (HijriService.instance.isRamadan) {
      // A week ahead, so the alerts still fire on days the app is not opened.
      await scheduleRamadanAlertsAhead();
    }

    await scheduleFastingReminders(settings);
    
    if (settings.whiteDaysReminder) {
      await scheduleWhiteDaysReminder();
    }
    
    if (settings.kahfReminder) {
      await scheduleKahfReminder();
    }
    
    if (settings.lastThirdReminder) {
      await scheduleLastThirdReminder();
    }

    if (settings.azkarAfterPrayer) {
      await scheduleAzkarReminders();
    }
    
    // Check for Ramadan Greeting (1st day)
    await checkAndShowRamadanGreeting();
    
    // Check for Eid Al-Fitr Greeting (Shawwal 1)
    await checkAndShowEidGreeting();
    
    // Show persistent notification if enabled
    if (settings.persistentNotificationEnabled) {
      await showPersistentPrayerNotification();
    }
  }

  // Check and show Ramadan Greeting (Once per year on 1st Ramadan)
  Future<void> checkAndShowRamadanGreeting() async {
    if (HijriService.instance.isRamadan && HijriService.instance.today.hDay == 1) {
      final prefs = await SharedPreferences.getInstance();
      final currentHijriYear = HijriService.instance.today.hYear;
      final lastGreetingYear = prefs.getInt('last_ramadan_greeting_year');

      if (lastGreetingYear != currentHijriYear) {
        await _scheduleNotification(
          id: 800,
          title: 'رمضان كريم! 🌙',
          body: 'كل عام وأنتم بخير.. مبارك عليكم الشهر',
          scheduledTime: DateTime.now().add(const Duration(seconds: 5)),
          channelId: AppConstants.ramadanChannelId,
          payload: 'ramadan_greeting',
        );
        
        await prefs.setInt('last_ramadan_greeting_year', currentHijriYear);
      }
    }
  }

  // Check and show Eid Al-Fitr Greeting (Once per year on Shawwal 1)
  Future<void> checkAndShowEidGreeting() async {
    if (HijriService.instance.isEidAlFitr) {
      final prefs = await SharedPreferences.getInstance();
      final currentHijriYear = HijriService.instance.today.hYear;
      final lastEidGreetingYear = prefs.getInt('last_eid_fitr_greeting_year');

      if (lastEidGreetingYear != currentHijriYear) {
        await _scheduleNotification(
          id: 801,
          title: 'عيد مبارك! 🎉',
          body: 'كل عام وأنتم بخير.. تقبل الله منا ومنكم صالح الأعمال',
          scheduledTime: DateTime.now().add(const Duration(seconds: 5)),
          channelId: AppConstants.ramadanChannelId,
          payload: 'eid_greeting',
        );
        
        await prefs.setInt('last_eid_fitr_greeting_year', currentHijriYear);
      }
    }
  }

  // Schedule Azkar Reminder (15 minutes after each prayer)
  Future<void> scheduleAzkarReminders() async {
    final prayerService = PrayerTimeService.instance;
    final prayers = prayerService.getAllPrayerTimes();
    
    int id = 300;
    
    for (final entry in prayers.entries) {
      // Skip sunrise
      if (entry.key == 'sunrise') continue;
      
      final prayerTime = entry.value;
      if (prayerTime == null) continue;
      
      // Schedule 25 minutes after prayer
      final reminderTime = prayerTime.add(const Duration(minutes: 25));
      
      if (reminderTime.isAfter(DateTime.now())) {
        await _scheduleNotification(
          id: id++,
          title: 'أذكار ما بعد الصلاة 📿',
          body: 'لا تنس قراءة الأذكار - تقبل الله طاعتكم',
          scheduledTime: reminderTime,
          channelId: AppConstants.reminderChannelId,
          payload: 'azkar_reminder',
        );
      }
    }
  }

  // Show persistent ongoing notification with next prayer time
  Future<void> showPersistentPrayerNotification() async {
    debugPrint('showPersistentPrayerNotification: Starting...');
    
    final prayerService = PrayerTimeService.instance;
    final nextPrayer = prayerService.nextPrayer;
    final nextPrayerTime = prayerService.nextPrayerTime;
    
    debugPrint('showPersistentPrayerNotification: nextPrayer=$nextPrayer, nextPrayerTime=$nextPrayerTime');
    
    if (nextPrayer == null || nextPrayerTime == null) {
      debugPrint('showPersistentPrayerNotification: No prayer data, returning');
      return;
    }
    
    final prayerName = AppConstants.prayerNamesAr[nextPrayer] ?? nextPrayer;
    final timeStr = '${nextPrayerTime.hour.toString().padLeft(2, '0')}:${nextPrayerTime.minute.toString().padLeft(2, '0')}';
    final remaining = prayerService.timeUntilNextPrayer;
    
    String remainingStr = '';
    if (remaining != null) {
      final hours = remaining.inHours;
      final minutes = remaining.inMinutes % 60;
      if (hours > 0) {
        remainingStr = 'بعد $hours ساعة و $minutes دقيقة';
      } else {
        remainingStr = 'بعد $minutes دقيقة';
      }
    }

    const androidDetails = AndroidNotificationDetails(
      'prayer_time_channel',
      'وقت الصلاة',
      channelDescription: 'إشعار دائم بوقت الصلاة القادمة',
      importance: Importance.high,
      priority: Priority.high,
      ongoing: true,
      autoCancel: false,
      showWhen: false,
      playSound: false,
      enableVibration: false,
      category: AndroidNotificationCategory.service,
      visibility: NotificationVisibility.public,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: false,
      presentBadge: true,
      presentSound: false,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      999, // Fixed ID for persistent notification
      'الصلاة القادمة: $prayerName',
      '$timeStr - $remainingStr',
      details,
    );
    
    debugPrint('showPersistentPrayerNotification: Notification shown for $prayerName at $timeStr');
  }

  // Cancel persistent notification
  Future<void> cancelPersistentNotification() async {
    await _notifications.cancel(999);
  }

  // Update persistent notification (call periodically)
  Future<void> updatePersistentNotification(SettingsProvider settings) async {
    if (settings.persistentNotificationEnabled) {
      await showPersistentPrayerNotification();
    } else {
      await cancelPersistentNotification();
    }
  }
}
