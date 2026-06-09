package com.sakeena.sakeena

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.sakeena.sakeena/notification"
    private val AUDIO_CHANNEL = "com.sakeena.sakeena/audio"
    private val TAG = "MainActivity"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Notification service channel
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startNotificationService" -> {
                    PrayerNotificationService.start(this)
                    result.success(true)
                }
                "stopNotificationService" -> {
                    PrayerNotificationService.stop(this)
                    result.success(true)
                }
                "updatePrayerInfo" -> {
                    val prayerName = call.argument<String>("prayerName") ?: ""
                    val prayerTime = call.argument<Long>("prayerTime") ?: 0L
                    PrayerNotificationService.updatePrayerInfo(this, prayerName, prayerTime)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        
        // Audio service channel for native MediaPlayer and alarm scheduling
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, AUDIO_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "playAdhan" -> {
                    val muezzinId = call.argument<String>("muezzinId") ?: "refaat"
                    AdhanAudioService.playAdhan(this, muezzinId)
                    result.success(true)
                }
                "playMorningBroadcast" -> {
                    AdhanAudioService.playMorningBroadcast(this)
                    result.success(true)
                }
                "playPreMaghribQuran" -> {
                    AdhanAudioService.playPreMaghribQuran(this)
                    result.success(true)
                }
                "playIftarCannon" -> {
                    AdhanAudioService.playIftarCannon(this)
                    result.success(true)
                }
                "stopAudio" -> {
                    AdhanAudioService.stop(this)
                    result.success(true)
                }
                "isPlaying" -> {
                    result.success(AdhanAudioService.isPlaying())
                }
                "scheduleAdhanAlarm" -> {
                    val timeMillis = call.argument<Long>("timeMillis") ?: 0L
                    val alarmId = call.argument<Int>("alarmId") ?: 0
                    val success = scheduleNativeAdhanAlarm(timeMillis, alarmId)
                    result.success(success)
                }
                "scheduleBroadcastAlarm" -> {
                    val timeMillis = call.argument<Long>("timeMillis") ?: 0L
                    val success = scheduleNativeBroadcastAlarm(timeMillis)
                    result.success(success)
                }
                "schedulePreMaghribQuranAlarm" -> {
                    val timeMillis = call.argument<Long>("timeMillis") ?: 0L
                    val success = scheduleNativePreMaghribQuranAlarm(timeMillis)
                    result.success(success)
                }
                "scheduleIftarCannonAlarm" -> {
                    val timeMillis = call.argument<Long>("timeMillis") ?: 0L
                    val success = scheduleNativeIftarCannonAlarm(timeMillis)
                    result.success(success)
                }
                "cancelAlarm" -> {
                    val alarmId = call.argument<Int>("alarmId") ?: 0
                    cancelNativeAlarm(alarmId)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Handle intent actions from notification
        intent?.action?.let { action ->
            when (action) {
                "OPEN_AZKAR" -> {
                    // Navigate to Azkar screen - this will be handled by Flutter
                }
            }
        }
    }
    
    /**
     * Schedule a native Android alarm to play Adhan at the specified time.
     * This uses Android's AlarmManager with exact timing and triggers AdhanAlarmReceiver.
     */
    private fun scheduleNativeAdhanAlarm(timeMillis: Long, alarmId: Int): Boolean {
        return try {
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            
            val intent = Intent(this, AdhanAlarmReceiver::class.java).apply {
                action = AdhanAlarmReceiver.ACTION_PLAY_ADHAN
            }
            
            val pendingIntent = PendingIntent.getBroadcast(
                this,
                alarmId,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            
            // Use setAlarmClock for highest priority (will show in status bar and wake device)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                val alarmClockInfo = AlarmManager.AlarmClockInfo(timeMillis, pendingIntent)
                alarmManager.setAlarmClock(alarmClockInfo, pendingIntent)
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, timeMillis, pendingIntent)
            }
            
            Log.d(TAG, "Scheduled adhan alarm at $timeMillis with ID $alarmId")
            true
        } catch (e: Exception) {
            Log.e(TAG, "Error scheduling adhan alarm", e)
            false
        }
    }
    
    /**
     * Schedule a native Android alarm to play morning broadcast at the specified time.
     */
    private fun scheduleNativeBroadcastAlarm(timeMillis: Long): Boolean {
        return try {
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            
            val intent = Intent(this, AdhanAlarmReceiver::class.java).apply {
                action = AdhanAlarmReceiver.ACTION_PLAY_BROADCAST
            }
            
            val pendingIntent = PendingIntent.getBroadcast(
                this,
                9999,  // Fixed ID for broadcast alarm
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                val alarmClockInfo = AlarmManager.AlarmClockInfo(timeMillis, pendingIntent)
                alarmManager.setAlarmClock(alarmClockInfo, pendingIntent)
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, timeMillis, pendingIntent)
            }
            
            Log.d(TAG, "Scheduled broadcast alarm at $timeMillis")
            true
        } catch (e: Exception) {
            Log.e(TAG, "Error scheduling broadcast alarm", e)
            false
        }
    }
    
    /**
     * Schedule a native Android alarm to play Pre-Maghrib Quran at the specified time.
     */
    private fun scheduleNativePreMaghribQuranAlarm(timeMillis: Long): Boolean {
        return try {
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            
            val intent = Intent(this, AdhanAlarmReceiver::class.java).apply {
                action = AdhanAlarmReceiver.ACTION_PLAY_PRE_MAGHRIB_QURAN
            }
            
            val pendingIntent = PendingIntent.getBroadcast(
                this,
                760,  // Fixed ID for Pre-Maghrib Quran alarm
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                val alarmClockInfo = AlarmManager.AlarmClockInfo(timeMillis, pendingIntent)
                alarmManager.setAlarmClock(alarmClockInfo, pendingIntent)
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, timeMillis, pendingIntent)
            }
            
            Log.d(TAG, "Scheduled pre-Maghrib Quran alarm at $timeMillis")
            true
        } catch (e: Exception) {
            Log.e(TAG, "Error scheduling pre-Maghrib Quran alarm", e)
            false
        }
    }
    
    /**
     * Schedule a native Android alarm to play Iftar Cannon at the specified time.
     */
    private fun scheduleNativeIftarCannonAlarm(timeMillis: Long): Boolean {
        return try {
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            
            val intent = Intent(this, AdhanAlarmReceiver::class.java).apply {
                action = AdhanAlarmReceiver.ACTION_PLAY_IFTAR_CANNON
            }
            
            val pendingIntent = PendingIntent.getBroadcast(
                this,
                761,  // Fixed ID for Iftar Cannon alarm
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                val alarmClockInfo = AlarmManager.AlarmClockInfo(timeMillis, pendingIntent)
                alarmManager.setAlarmClock(alarmClockInfo, pendingIntent)
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, timeMillis, pendingIntent)
            }
            
            Log.d(TAG, "Scheduled iftar cannon alarm at $timeMillis")
            true
        } catch (e: Exception) {
            Log.e(TAG, "Error scheduling iftar cannon alarm", e)
            false
        }
    }
    
    /**
     * Cancel a previously scheduled alarm.
     */
    private fun cancelNativeAlarm(alarmId: Int) {
        try {
            val alarmManager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            
            val intent = Intent(this, AdhanAlarmReceiver::class.java)
            val pendingIntent = PendingIntent.getBroadcast(
                this,
                alarmId,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            
            alarmManager.cancel(pendingIntent)
            Log.d(TAG, "Cancelled alarm with ID $alarmId")
        } catch (e: Exception) {
            Log.e(TAG, "Error cancelling alarm", e)
        }
    }
}
