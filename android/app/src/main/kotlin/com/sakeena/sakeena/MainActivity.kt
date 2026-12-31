package com.sakeena.sakeena

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.Log
import java.io.File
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
                    val ramadan = call.argument<Boolean>("ramadan") ?: false
                    val success = NativeAlarms.schedule(this, AdhanAlarmReceiver.ACTION_PLAY_ADHAN, alarmId, timeMillis, ramadan)
                    result.success(success)
                }
                "scheduleBroadcastAlarm" -> {
                    val timeMillis = call.argument<Long>("timeMillis") ?: 0L
                    val success = scheduleNativeBroadcastAlarm(timeMillis)
                    result.success(success)
                }
                "schedulePreMaghribQuranAlarm" -> {
                    val timeMillis = call.argument<Long>("timeMillis") ?: 0L
                    val alarmId = call.argument<Int>("alarmId") ?: 760
                    val success = scheduleNativePreMaghribQuranAlarm(timeMillis, alarmId)
                    result.success(success)
                }
                "scheduleIftarCannonAlarm" -> {
                    val timeMillis = call.argument<Long>("timeMillis") ?: 0L
                    val alarmId = call.argument<Int>("alarmId") ?: 761
                    val success = scheduleNativeIftarCannonAlarm(timeMillis, alarmId)
                    result.success(success)
                }
                "cancelAlarmRange" -> {
                    val from = call.argument<Int>("from") ?: 0
                    val to = call.argument<Int>("to") ?: 0
                    for (id in from..to) NativeAlarms.cancel(this, id)
                    result.success(true)
                }
                "scheduleReminder" -> {
                    val timeMillis = call.argument<Long>("timeMillis") ?: 0L
                    val alarmId = call.argument<Int>("alarmId") ?: 0
                    val title = call.argument<String>("title") ?: ""
                    val body = call.argument<String>("body") ?: ""
                    val repeatDays = call.argument<Int>("repeatDays") ?: 0
                    val success = NativeAlarms.schedule(
                        this,
                        AdhanAlarmReceiver.ACTION_REMINDER,
                        alarmId,
                        timeMillis,
                        false,
                        title,
                        body,
                        repeatDays
                    )
                    result.success(success)
                }
                "extractRawAudio" -> {
                    val name = call.argument<String>("name") ?: ""
                    try {
                        result.success(extractRawAudio(name))
                    } catch (error: Exception) {
                        result.error("extract_failed", error.message, null)
                    }
                }
                "deleteCachedAudio" -> {
                    val name = call.argument<String>("name") ?: ""
                    result.success(deleteCachedAudio(name))
                }
                "openAutoStartSettings" -> {
                    result.success(openAutoStartSettings())
                }
                "cancelAlarm" -> {
                    val alarmId = call.argument<Int>("alarmId") ?: 0
                    cancelNativeAlarm(alarmId)
                    result.success(true)
                }
                "updateWidgetSchedule" -> {
                    val json = call.argument<String>("json") ?: "[]"
                    PrayerWidgetProvider.saveSchedule(this, json)
                    result.success(true)
                }
                "scheduleSuhoorAlarm" -> {
                    val timeMillis = call.argument<Long>("timeMillis") ?: 0L
                    val alarmId = call.argument<Int>("alarmId") ?: 830
                    val ok = NativeAlarms.schedule(
                        this,
                        AdhanAlarmReceiver.ACTION_SUHOOR_REMINDER,
                        alarmId,
                        timeMillis,
                        false
                    )
                    result.success(ok)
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
    
    /** Opens the phone maker's "auto-start / background run" page when we know it, else the app page. */
    private fun openAutoStartSettings(): String {
        val candidates = listOf(
            "com.coloros.safecenter" to "com.coloros.safecenter.startupapp.StartupAppListActivity",
            "com.coloros.safecenter" to "com.coloros.safecenter.permission.startup.StartupAppListActivity",
            "com.oppo.safe" to "com.oppo.safe.permission.startup.StartupAppListActivity",
            "com.miui.securitycenter" to "com.miui.permcenter.autostart.AutoStartManagementActivity",
            "com.huawei.systemmanager" to "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
            "com.vivo.permissionmanager" to "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"
        )
        for ((pkg, cls) in candidates) {
            try {
                val intent = Intent().setComponent(ComponentName(pkg, cls)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
                return "oem"
            } catch (e: Exception) {
                Log.d(TAG, "No autostart page $pkg/$cls")
            }
        }
        return try {
            val intent = Intent(android.provider.Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(android.net.Uri.parse("package:$packageName"))
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            "app"
        } catch (e: Exception) {
            "none"
        }
    }

    private fun scheduleNativeAdhanAlarm(timeMillis: Long, alarmId: Int): Boolean =
        NativeAlarms.schedule(this, AdhanAlarmReceiver.ACTION_PLAY_ADHAN, alarmId, timeMillis)

    private fun scheduleNativeBroadcastAlarm(timeMillis: Long): Boolean =
        NativeAlarms.schedule(this, AdhanAlarmReceiver.ACTION_PLAY_BROADCAST, 9999, timeMillis)

    private fun scheduleNativePreMaghribQuranAlarm(timeMillis: Long, alarmId: Int = 760): Boolean =
        NativeAlarms.schedule(this, AdhanAlarmReceiver.ACTION_PLAY_PRE_MAGHRIB_QURAN, alarmId, timeMillis)

    private fun scheduleNativeIftarCannonAlarm(timeMillis: Long, alarmId: Int = 761): Boolean =
        NativeAlarms.schedule(this, AdhanAlarmReceiver.ACTION_PLAY_IFTAR_CANNON, alarmId, timeMillis)

    private fun cancelNativeAlarm(alarmId: Int) {
        NativeAlarms.cancel(this, alarmId)
    }

    /**
     * Copies a bundled res/raw track into the cache and returns its path, so the
     * Dart player can play it. Returns null when the resource is missing.
     */
    private fun extractRawAudio(name: String): String? {
        val fileName = name.substringAfterLast('/')
        if (fileName.isEmpty()) return null
        val resourceId = resources.getIdentifier(fileName.substringBeforeLast('.', fileName), "raw", packageName)
        if (resourceId == 0) {
            Log.w(TAG, "no res/raw resource for $fileName")
            return null
        }
        val directory = File(cacheDir, "audio")
        if (!directory.exists() && !directory.mkdirs()) return null
        val target = File(directory, fileName)
        if (target.exists() && target.length() > 0) return target.absolutePath
        val temporary = File(directory, "$fileName.part")
        resources.openRawResource(resourceId).use { input ->
            temporary.outputStream().use { output -> input.copyTo(output) }
        }
        if (target.exists()) target.delete()
        if (!temporary.renameTo(target)) {
            temporary.delete()
            return null
        }
        return target.absolutePath
    }

    /** Removes the cache copy made by [extractRawAudio]. */
    private fun deleteCachedAudio(name: String): Boolean {
        val target = File(File(cacheDir, "audio"), name.substringAfterLast('/'))
        return !target.exists() || target.delete()
    }
}
