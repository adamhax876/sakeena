import 'package:workmanager/workmanager.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:adhan/adhan.dart';
import '../constants/app_constants.dart';

const String notificationUpdateTask = 'notification_update_task';

// This MUST be a top-level function
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == notificationUpdateTask) {
      await _updatePrayerNotification();
    }
    return Future.value(true);
  });
}

Future<void> _updatePrayerNotification() async {
  // Get saved location
  final prefs = await SharedPreferences.getInstance();
  final lat = prefs.getDouble(AppConstants.keyLatitude);
  final lng = prefs.getDouble(AppConstants.keyLongitude);
  
  if (lat == null || lng == null) return;
  
  // Calculate prayer times
  final coordinates = Coordinates(lat, lng);
  final params = CalculationMethod.egyptian.getParameters();
  params.madhab = Madhab.shafi;
  
  final now = DateTime.now();
  final prayerTimes = PrayerTimes.today(coordinates, params);
  
  // Find next prayer
  String? nextPrayer;
  DateTime? nextPrayerTime;
  
  final prayers = {
    'fajr': prayerTimes.fajr,
    'sunrise': prayerTimes.sunrise,
    'dhuhr': prayerTimes.dhuhr,
    'asr': prayerTimes.asr,
    'maghrib': prayerTimes.maghrib,
    'isha': prayerTimes.isha,
  };
  
  for (final entry in prayers.entries) {
    if (entry.value.isAfter(now)) {
      nextPrayer = entry.key;
      nextPrayerTime = entry.value;
      break;
    }
  }
  
  // If all prayers passed, get tomorrow's fajr
  if (nextPrayer == null) {
    final tomorrow = now.add(const Duration(days: 1));
    final tomorrowPrayers = PrayerTimes(
      Coordinates(lat, lng),
      DateComponents(tomorrow.year, tomorrow.month, tomorrow.day),
      params,
    );
    nextPrayer = 'fajr';
    nextPrayerTime = tomorrowPrayers.fajr;
  }
  
  if (nextPrayerTime == null) return;
  
  // Calculate remaining time
  final remaining = nextPrayerTime.difference(now);
  final hours = remaining.inHours;
  final minutes = remaining.inMinutes % 60;
  
  String remainingStr;
  if (hours > 0) {
    remainingStr = 'بعد $hours ساعة و $minutes دقيقة';
  } else {
    remainingStr = 'بعد $minutes دقيقة';
  }
  
  final prayerName = AppConstants.prayerNamesAr[nextPrayer] ?? nextPrayer;
  final timeStr = '${nextPrayerTime.hour.toString().padLeft(2, '0')}:${nextPrayerTime.minute.toString().padLeft(2, '0')}';
  
  // Show notification
  final notificationsPlugin = FlutterLocalNotificationsPlugin();
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);
  await notificationsPlugin.initialize(initSettings);
  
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

  const details = NotificationDetails(android: androidDetails);

  await notificationsPlugin.show(
    999,
    'الصلاة القادمة: $prayerName',
    '$timeStr - $remainingStr',
    details,
  );
}

class BackgroundNotificationService {
  static final BackgroundNotificationService _instance = BackgroundNotificationService._();
  static BackgroundNotificationService get instance => _instance;
  
  BackgroundNotificationService._();
  
  bool _isInitialized = false;
  
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false,
    );
    
    _isInitialized = true;
  }
  
  /// Start periodic notification updates every 15 minutes (minimum for workmanager)
  Future<void> startPeriodicUpdates() async {
    if (!_isInitialized) await initialize();
    
    // Cancel any existing task
    await Workmanager().cancelByUniqueName(notificationUpdateTask);
    
    // Register periodic task - minimum is 15 minutes on most devices
    await Workmanager().registerPeriodicTask(
      notificationUpdateTask,
      notificationUpdateTask,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.not_required,
        requiresBatteryNotLow: false,
        requiresCharging: false,
        requiresDeviceIdle: false,
        requiresStorageNotLow: false,
      ),
      existingWorkPolicy: ExistingWorkPolicy.replace,
    );
  }
  
  Future<void> stopPeriodicUpdates() async {
    await Workmanager().cancelByUniqueName(notificationUpdateTask);
  }
}
