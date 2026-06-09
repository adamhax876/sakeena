import 'dart:async';
import 'package:flutter_local_notifications/flutter_local_notifications.dart' as fln;
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:adhan/adhan.dart';
import '../constants/app_constants.dart';
import 'audio_service.dart';

// The callback function should always be a top-level function.
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(PrayerNotificationTaskHandler());
}

class PrayerNotificationTaskHandler extends TaskHandler {
  final fln.FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin = fln.FlutterLocalNotificationsPlugin();

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    // Initialize local notifications for the 5-minute alert
    const androidSettings = fln.AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = fln.InitializationSettings(android: androidSettings);
    await _flutterLocalNotificationsPlugin.initialize(initSettings);
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    _checkAndPlayPendingAudio();
    _updateNotification();
  }

  /// Check for pending audio from alarm callbacks and play via AudioService
  Future<void> _checkAndPlayPendingAudio() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pendingAudio = prefs.getString('pending_audio_play');
      
      if (pendingAudio != null && pendingAudio.isNotEmpty) {
        print('ForegroundService: Found pending audio: $pendingAudio');
        
        // Clear the pending flag immediately to avoid replay
        await prefs.remove('pending_audio_play');
        
        // Play the audio via AudioService (which has audio_session configured)
        if (pendingAudio == 'morning_broadcast') {
          await AudioService.instance.playMorningBroadcast();
        } else if (pendingAudio.startsWith('adhan_')) {
          final muezzinId = pendingAudio.replaceFirst('adhan_', '');
          await AudioService.instance.playAdhan(muezzinId);
        }
        
        print('ForegroundService: Audio playback started for: $pendingAudio');
      }
    } catch (e) {
      print('ForegroundService: Error playing pending audio: $e');
    }
  }

  void _updateNotification() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // ... (existing calculation code) ...
      
      // Try to calculate dynamically first
      final double? lat = prefs.getDouble(AppConstants.keyLatitude);
      final double? lng = prefs.getDouble(AppConstants.keyLongitude);
      // final String? methodStr = prefs.getString(AppConstants.keyCalculationMethod);
      
      String? nextPrayerKey;
      DateTime? nextPrayerTime;
      
      if (lat != null && lng != null) {
        final coordinates = Coordinates(lat, lng);
        final params = CalculationMethod.egyptian.getParameters();
        params.madhab = Madhab.shafi;
        
        // Use saved calculation method if available
        // if (methodStr != null) { ... }
        
        final now = DateTime.now();
        final prayerTimes = PrayerTimes.today(coordinates, params);
        
        // Find next prayer
        if (prayerTimes.fajr.isAfter(now)) {
          nextPrayerKey = 'fajr';
          nextPrayerTime = prayerTimes.fajr;
        } else if (prayerTimes.sunrise.isAfter(now)) {
          nextPrayerKey = 'sunrise';
          nextPrayerTime = prayerTimes.sunrise;
        } else if (prayerTimes.dhuhr.isAfter(now)) {
          nextPrayerKey = 'dhuhr';
          nextPrayerTime = prayerTimes.dhuhr;
        } else if (prayerTimes.asr.isAfter(now)) {
          nextPrayerKey = 'asr';
          nextPrayerTime = prayerTimes.asr;
        } else if (prayerTimes.maghrib.isAfter(now)) {
          nextPrayerKey = 'maghrib';
          nextPrayerTime = prayerTimes.maghrib;
        } else if (prayerTimes.isha.isAfter(now)) {
          nextPrayerKey = 'isha';
          nextPrayerTime = prayerTimes.isha;
        } else {
          // All passed, get next day Fajr
          final tomorrow = now.add(const Duration(days: 1));
           final tomorrowPrayers = PrayerTimes(
            coordinates,
            DateComponents(tomorrow.year, tomorrow.month, tomorrow.day),
            params,
          );
          nextPrayerKey = 'fajr';
          nextPrayerTime = tomorrowPrayers.fajr;
        }
      } 
      
      // Fallback to static prefs if calculation failed
      if (nextPrayerKey == null || nextPrayerTime == null) {
        nextPrayerKey = prefs.getString('next_prayer_name');
        final nextPrayerTimeMs = prefs.getInt('next_prayer_time');
        if (nextPrayerTimeMs != null) {
          nextPrayerTime = DateTime.fromMillisecondsSinceEpoch(nextPrayerTimeMs);
        }
      }

      if (nextPrayerKey != null && nextPrayerTime != null) {
        final prayerName = AppConstants.prayerNamesAr[nextPrayerKey] ?? nextPrayerKey;
        final now = DateTime.now();
        
        // Calculate remaining time
        final remaining = nextPrayerTime.difference(now);
        
        if (remaining.isNegative) {
           FlutterForegroundTask.updateService(
            notificationTitle: '🕌 $prayerName',
            notificationText: 'حان وقت الصلاة',
          );
        } else {
          final hours = remaining.inHours;
          final minutes = remaining.inMinutes % 60;
          final seconds = remaining.inSeconds % 60;
          
          String remainingStr;
          if (hours > 0) {
            remainingStr = 'بعد $hours:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
          } else {
            remainingStr = 'بعد $minutes:${seconds.toString().padLeft(2, '0')}';
          }
          
          // Convert to 12-hour format with Arabic AM/PM
          final hour24 = nextPrayerTime.hour;
          final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
          final amPm = hour24 < 12 ? 'ص' : 'م';
          final timeStr = '${hour12.toString().padLeft(2, '0')}:${nextPrayerTime.minute.toString().padLeft(2, '0')} $amPm';
          
          FlutterForegroundTask.updateService(
            notificationTitle: '🕌 $prayerName - $timeStr',
            notificationText: remainingStr,
          );
          
          // Trigger a separate High Priority notification at 5 minutes mark
          /*
          if (remaining.inMinutes == 5 && remaining.inSeconds % 60 == 0) {
            // Temporarily disabled due to crash causing service restart loop
             const androidDetails = fln.AndroidNotificationDetails(
              'sakeena_alert_channel',
              'تنبيه قرب الصلاة',
              channelDescription: 'تنبيه قبل الصلاة بـ 5 دقائق',
              importance: fln.Importance.max,
              priority: fln.Priority.max,
              playSound: true,
              enableVibration: true,
            );
            const details = fln.NotificationDetails(android: androidDetails);
            await _flutterLocalNotificationsPlugin.show(
              888,
              'اقتربت الصلاة! 🕌',
              'باقي 5 دقائق على $prayerName',
              details,
            );
          }
          */
        }
      }
    } catch (e) {
      // Silently handle errors
      print('Error updating notification: $e');
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {
    // Called when the task is destroyed
  }

  @override
  void onReceiveData(Object data) {
    // Called when data is received from the main isolate
  }

  @override
  void onNotificationButtonPressed(String id) {
    // Handle notification button press
    if (id == 'stopButton') {
      FlutterForegroundTask.stopService();
    }
  }

  @override
  void onNotificationPressed() {
    // Called when the notification is pressed
    FlutterForegroundTask.launchApp('/');
  }

  @override
  void onNotificationDismissed() {
    // Called when notification is dismissed (Android 14+)
  }
}

class ForegroundNotificationService {
  static final ForegroundNotificationService _instance = ForegroundNotificationService._();
  static ForegroundNotificationService get instance => _instance;
  
  ForegroundNotificationService._();

  Future<void> initialize() async {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'sakeena_prayer_channel_v4',
        channelName: 'وقت الصلاة',
        channelDescription: 'إشعار دائم بوقت الصلاة القادمة',
        channelImportance: NotificationChannelImportance.DEFAULT,
        priority: NotificationPriority.DEFAULT,
        visibility: NotificationVisibility.VISIBILITY_PUBLIC,
        playSound: false,
        enableVibration: false,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(1000), // Update every 1 second
        autoRunOnBoot: true,
        autoRunOnMyPackageReplaced: true,
        allowWakeLock: true,
        allowWifiLock: false,
      ),
    );
  }

  Future<void> startService() async {
    if (await FlutterForegroundTask.isRunningService) {
      return;
    }

    await FlutterForegroundTask.startService(
      serviceId: 256,
      notificationTitle: '🕌 سكينة - مواقيت الصلاة',
      notificationText: 'جاري تحميل مواقيت الصلاة...',
      callback: startCallback,
    );
    print('Foreground Notification Service: Started service.');
  }

  Future<void> stopService() async {
    await FlutterForegroundTask.stopService();
  }

  Future<bool> isRunning() async {
    return FlutterForegroundTask.isRunningService;
  }
}
