import 'package:flutter/services.dart';
import 'prayer_time_service.dart';
import '../constants/app_constants.dart';

class NativeNotificationService {
  static const MethodChannel _channel = MethodChannel('com.sakeena.sakeena/notification');
  static NativeNotificationService? _instance;
  
  NativeNotificationService._();
  
  static NativeNotificationService get instance {
    _instance ??= NativeNotificationService._();
    return _instance!;
  }
  
  /// Start the native custom notification service
  Future<void> startService() async {
    try {
      await _channel.invokeMethod('startNotificationService');
      // Update with current prayer info
      await updatePrayerInfo();
    } catch (e) {
      print('Error starting native notification service: $e');
    }
  }
  
  /// Stop the native notification service
  Future<void> stopService() async {
    try {
      await _channel.invokeMethod('stopNotificationService');
    } catch (e) {
      print('Error stopping native notification service: $e');
    }
  }
  
  /// Update the notification with current prayer info
  Future<void> updatePrayerInfo() async {
    try {
      final prayerService = PrayerTimeService.instance;
      final nextPrayer = prayerService.nextPrayer;
      final nextPrayerTime = prayerService.nextPrayerTime;
      
      if (nextPrayer != null && nextPrayerTime != null) {
        final prayerName = AppConstants.prayerNamesAr[nextPrayer] ?? nextPrayer;
        
        await _channel.invokeMethod('updatePrayerInfo', {
          'prayerName': prayerName,
          'prayerTime': nextPrayerTime.millisecondsSinceEpoch,
        });
      }
    } catch (e) {
      print('Error updating prayer info: $e');
    }
  }
}
