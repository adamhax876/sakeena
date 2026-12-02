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
    
    private fun scheduleNativeAdhanAlarm(timeMillis: Long, alarmId: Int): Boolean =
        NativeAlarms.schedule(this, AdhanAlarmReceiver.ACTION_PLAY_ADHAN, alarmId, timeMillis)

    private fun scheduleNativeBroadcastAlarm(timeMillis: Long): Boolean =
        NativeAlarms.schedule(this, AdhanAlarmReceiver.ACTION_PLAY_BROADCAST, 9999, timeMillis)

    private fun scheduleNativePreMaghribQuranAlarm(timeMillis: Long): Boolean =
        NativeAlarms.schedule(this, AdhanAlarmReceiver.ACTION_PLAY_PRE_MAGHRIB_QURAN, 760, timeMillis)

    private fun scheduleNativeIftarCannonAlarm(timeMillis: Long): Boolean =
        NativeAlarms.schedule(this, AdhanAlarmReceiver.ACTION_PLAY_IFTAR_CANNON, 761, timeMillis)

    private fun cancelNativeAlarm(alarmId: Int) {
        NativeAlarms.cancel(this, alarmId)
    }
}
