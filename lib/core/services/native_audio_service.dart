import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

/// Flutter wrapper for native Android AdhanAudioService.
/// Uses native MediaPlayer with AUDIO_USAGE_ALARM for uninterruptible audio playback.
class NativeAudioService {
  static const _channel = MethodChannel('com.sakeena.sakeena/audio');
  
  static NativeAudioService? _instance;
  static NativeAudioService get instance {
    _instance ??= NativeAudioService._();
    return _instance!;
  }
  
  NativeAudioService._();
  
  /// Play Adhan using native Android MediaPlayer service.
  /// This audio cannot be interrupted by system events.
  Future<void> playAdhan(String muezzinId) async {
    try {
      await _channel.invokeMethod('playAdhan', {'muezzinId': muezzinId});
      debugPrint('NativeAudioService: playAdhan called with muezzin: $muezzinId');
    } catch (e) {
      debugPrint('NativeAudioService: Error playing adhan: $e');
    }
  }
  
  /// Play morning broadcast (Quran recitation) using native Android MediaPlayer.
  /// This audio cannot be interrupted by system events.
  Future<void> playMorningBroadcast() async {
    try {
      await _channel.invokeMethod('playMorningBroadcast');
      debugPrint('NativeAudioService: playMorningBroadcast called');
    } catch (e) {
      debugPrint('NativeAudioService: Error playing morning broadcast: $e');
    }
  }
  
  /// Play the Pre-Maghrib Quran recitation through the native player.
  Future<void> playPreMaghribQuran() async {
    try {
      await _channel.invokeMethod('playPreMaghribQuran');
    } catch (e) {
      debugPrint('NativeAudioService: Error playing pre-Maghrib Quran: $e');
    }
  }

  /// Play the iftar cannon through the native player.
  Future<void> playIftarCannon() async {
    try {
      await _channel.invokeMethod('playIftarCannon');
    } catch (e) {
      debugPrint('NativeAudioService: Error playing iftar cannon: $e');
    }
  }

  /// Stop any currently playing audio.
  Future<void> stop() async {
    try {
      await _channel.invokeMethod('stopAudio');
      debugPrint('NativeAudioService: stopAudio called');
    } catch (e) {
      debugPrint('NativeAudioService: Error stopping audio: $e');
    }
  }
  
  /// Check if audio is currently playing.
  Future<bool> isPlaying() async {
    try {
      final result = await _channel.invokeMethod<bool>('isPlaying');
      return result ?? false;
    } catch (e) {
      debugPrint('NativeAudioService: Error checking isPlaying: $e');
      return false;
    }
  }
  
  /// Schedule a native Android alarm to play Adhan at the specified time.
  /// Uses Android's AlarmManager with setAlarmClock for highest priority.
  /// [time] - The DateTime when the adhan should play
  /// [alarmId] - Unique ID for this alarm (use prayer index + day offset)
  Future<bool> scheduleAdhanAlarm(DateTime time, int alarmId, {bool ramadan = false}) async {
    try {
      final timeMillis = time.millisecondsSinceEpoch;
      final result = await _channel.invokeMethod<bool>('scheduleAdhanAlarm', {
        'timeMillis': timeMillis,
        'alarmId': alarmId,
        'ramadan': ramadan,
      });
      debugPrint('NativeAudioService: Scheduled adhan alarm at $time with ID $alarmId');
      return result ?? false;
    } catch (e) {
      debugPrint('NativeAudioService: Error scheduling adhan alarm: $e');
      return false;
    }
  }
  
  /// Opens the maker-specific auto-start page (Realme/Oppo/Xiaomi...) or the app settings page.
  Future<String> openAutoStartSettings() async {
    try {
      return await _channel.invokeMethod<String>('openAutoStartSettings') ?? 'none';
    } catch (e) {
      debugPrint('NativeAudioService: Error opening auto-start settings: $e');
      return 'none';
    }
  }

  /// Schedule a native Android alarm to play morning broadcast at the specified time.
  Future<bool> scheduleBroadcastAlarm(DateTime time) async {
    try {
      final timeMillis = time.millisecondsSinceEpoch;
      final result = await _channel.invokeMethod<bool>('scheduleBroadcastAlarm', {
        'timeMillis': timeMillis,
      });
      debugPrint('NativeAudioService: Scheduled broadcast alarm at $time');
      return result ?? false;
    } catch (e) {
      debugPrint('NativeAudioService: Error scheduling broadcast alarm: $e');
      return false;
    }
  }
  
  /// Schedule a native Android alarm to play Pre-Maghrib Quran at the specified time.
  /// Uses Android's AlarmManager with setAlarmClock for highest priority (like Adhan).
  Future<bool> schedulePreMaghribQuranAlarm(DateTime time) async {
    try {
      final timeMillis = time.millisecondsSinceEpoch;
      final result = await _channel.invokeMethod<bool>('schedulePreMaghribQuranAlarm', {
        'timeMillis': timeMillis,
      });
      debugPrint('NativeAudioService: Scheduled Pre-Maghrib Quran alarm at $time');
      return result ?? false;
    } catch (e) {
      debugPrint('NativeAudioService: Error scheduling Pre-Maghrib Quran alarm: $e');
      return false;
    }
  }
  
  /// Schedule a native Android alarm to play Iftar Cannon at the specified time.
  /// Uses Android's AlarmManager with setAlarmClock for highest priority (like Adhan).
  Future<bool> scheduleIftarCannonAlarm(DateTime time) async {
    try {
      final timeMillis = time.millisecondsSinceEpoch;
      final result = await _channel.invokeMethod<bool>('scheduleIftarCannonAlarm', {
        'timeMillis': timeMillis,
      });
      debugPrint('NativeAudioService: Scheduled Iftar Cannon alarm at $time');
      return result ?? false;
    } catch (e) {
      debugPrint('NativeAudioService: Error scheduling Iftar Cannon alarm: $e');
      return false;
    }
  }
  
  /// Cancel a previously scheduled alarm.
  Future<void> cancelAlarm(int alarmId) async {
    try {
      await _channel.invokeMethod('cancelAlarm', {'alarmId': alarmId});
      debugPrint('NativeAudioService: Cancelled alarm with ID $alarmId');
    } catch (e) {
      debugPrint('NativeAudioService: Error cancelling alarm: $e');
    }
  }

  /// Native alarm for a Ramadan reminder with its own action name and unique id.
  Future<bool> scheduleCustomAlarm(String action, int alarmId, DateTime time) async {
    try {
      final result = await _channel.invokeMethod<bool>('scheduleCustomAlarm', {
        'action': action,
        'alarmId': alarmId,
        'timeMillis': time.millisecondsSinceEpoch,
      });
      return result ?? false;
    } catch (e) {
      debugPrint('NativeAudioService: Error scheduling custom alarm $alarmId: $e');
      return false;
    }
  }

  /// Gives the home-screen widget the coming prayers (JSON list of {name, time}).
  Future<void> updateWidgetSchedule(String json) async {
    try {
      await _channel.invokeMethod('updateWidgetSchedule', {'json': json});
    } catch (e) {
      debugPrint('NativeAudioService: Error updating widget schedule: $e');
    }
  }
}
