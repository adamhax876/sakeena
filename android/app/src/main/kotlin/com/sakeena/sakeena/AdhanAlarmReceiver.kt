package com.sakeena.sakeena

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat

/**
 * BroadcastReceiver that handles alarm events and starts the AdhanAudioService.
 * This receiver is triggered by AlarmManager and starts the native audio service
 * for uninterruptible audio playback.
 */
class AdhanAlarmReceiver : BroadcastReceiver() {
    
    companion object {
        private const val TAG = "AdhanAlarmReceiver"
        const val ACTION_PLAY_ADHAN = "com.sakeena.ACTION_ALARM_ADHAN"
        const val ACTION_PLAY_BROADCAST = "com.sakeena.ACTION_ALARM_BROADCAST"
        const val ACTION_PLAY_PRE_MAGHRIB_QURAN = "com.sakeena.ACTION_ALARM_PRE_MAGHRIB_QURAN"
        const val ACTION_PLAY_IFTAR_CANNON = "com.sakeena.ACTION_ALARM_IFTAR_CANNON"
        const val ACTION_SUHOOR_REMINDER = "com.sakeena.ACTION_ALARM_SUHOOR"
        const val EXTRA_MUEZZIN_ID = "muezzin_id"
        const val EXTRA_ALARM_ID = "alarm_id"
        const val EXTRA_IS_RAMADAN = "is_ramadan"
        
        // Alarm IDs for prayers (from main.dart scheduling)
        const val ALARM_ID_MAGHRIB = 4
        
        private const val ADHAN_NOTIFICATION_CHANNEL_ID = "adhan_notification_channel"
        private const val ADHAN_NOTIFICATION_ID = 500
        private const val SUHOOR_CHANNEL_ID = "suhoor_notification_channel"
        private const val SUHOOR_NOTIFICATION_ID = 501
    }
    
    override fun onReceive(context: Context, intent: Intent) {
        Log.d(TAG, "Alarm received: ${intent.action}")
        
        when (intent.action) {
            ACTION_PLAY_ADHAN -> {
                val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                var muezzinId = prefs.getString("flutter.selected_muezzin", "refaat") ?: "refaat"
                
                // Debug: Log all relevant values
                Log.d(TAG, "=== DEBUG Prayer Alarm ===")
                Log.d(TAG, "Muezzin from prefs: $muezzinId")
                
                // Check if Ramadan mode is active
                val ramadanMode = prefs.getBoolean("flutter.ramadan_mode", false)
                val autoRamadanMode = prefs.getBoolean("flutter.auto_ramadan_mode", false)
                // auto_ramadan_mode is only the "automatic" switch, not "it is Ramadan now".
                // The app writes is_ramadan_today every time it schedules alarms.
                // Each alarm carries its own flag (alarms are scheduled 14 days ahead).
                val isRamadanToday = intent.getBooleanExtra(EXTRA_IS_RAMADAN, prefs.getBoolean("flutter.is_ramadan_today", false))
                val isRamadan = ramadanMode || (autoRamadanMode && isRamadanToday)
                Log.d(TAG, "ramadan_mode: $ramadanMode, auto_ramadan_mode: $autoRamadanMode, isRamadan: $isRamadan")
                
                // Get alarm ID to identify which prayer this is
                val requestCode = intent.getIntExtra(EXTRA_ALARM_ID, -1)
                Log.d(TAG, "requestCode: $requestCode, ALARM_ID_MAGHRIB: $ALARM_ID_MAGHRIB")
                
                // For Maghrib during Ramadan, force Sheikh Refaat
                if (isRamadan && (requestCode % 10 == ALARM_ID_MAGHRIB)) {
                    Log.d(TAG, "Ramadan Maghrib detected - forcing Sheikh Refaat adhan")
                    muezzinId = "refaat"
                }
                
                // Show "حي على الصلاة" notification
                showAdhanNotification(context)
                
                Log.d(TAG, "Starting adhan with muezzin: $muezzinId")
                AdhanAudioService.playAdhan(context, muezzinId)
            }
            ACTION_PLAY_BROADCAST -> {
                val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                val isEnabled = prefs.getBoolean("flutter.morning_broadcast_enabled", true)
                if (isEnabled) {
                    Log.d(TAG, "Starting morning broadcast")
                    AdhanAudioService.playMorningBroadcast(context)
                } else {
                    Log.d(TAG, "Morning broadcast is disabled")
                }
            }
            ACTION_PLAY_PRE_MAGHRIB_QURAN -> {
                Log.d(TAG, "Starting pre-Maghrib Quran")
                AdhanAudioService.playPreMaghribQuran(context)
            }
            ACTION_PLAY_IFTAR_CANNON -> {
                Log.d(TAG, "Starting iftar cannon")
                AdhanAudioService.playIftarCannon(context)
            }
            ACTION_SUHOOR_REMINDER -> {
                val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                if (prefs.getBoolean("flutter.suhoor_alarm_enabled", true)) {
                    Log.d(TAG, "Showing suhoor reminder")
                    showSuhoorNotification(context)
                } else {
                    Log.d(TAG, "Suhoor reminder is disabled")
                }
            }
        }
    }
    
    private fun showSuhoorNotification(context: Context) {
        try {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    SUHOOR_CHANNEL_ID, "تنبيه السحور", NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "تنبيه السحور قبل الفجر في رمضان"
                    enableVibration(true)
                }
                nm.createNotificationChannel(channel)
            }
            val openIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            val pi = PendingIntent.getActivity(
                context, 0, openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val notification = NotificationCompat.Builder(context, SUHOOR_CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("وقت السحور 🌙")
                .setContentText("تسحّروا فإن في السحور بركة. باقي نص ساعة على الفجر")
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setAutoCancel(true)
                .setContentIntent(pi)
                .setDefaults(NotificationCompat.DEFAULT_ALL)
                .build()
            nm.notify(SUHOOR_NOTIFICATION_ID, notification)
        } catch (e: Exception) {
            Log.e(TAG, "Error showing suhoor notification", e)
        }
    }

    private fun showAdhanNotification(context: Context) {
        try {
            val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            
            // Create notification channel for Android O+
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    ADHAN_NOTIFICATION_CHANNEL_ID,
                    "إشعارات الصلاة",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "إشعار وقت الصلاة"
                    enableVibration(true)
                    setShowBadge(true)
                }
                notificationManager.createNotificationChannel(channel)
            }
            
            // Create intent to open app
            val openIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            
            // Build notification
            val notification = NotificationCompat.Builder(context, ADHAN_NOTIFICATION_CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle("حان وقت الصلاة 🕌")
                .setContentText("حي على الصلاة - حي على الفلاح")
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setAutoCancel(true)
                .setContentIntent(pendingIntent)
                .setDefaults(NotificationCompat.DEFAULT_VIBRATE)
                .build()
            
            notificationManager.notify(ADHAN_NOTIFICATION_ID, notification)
            Log.d(TAG, "Adhan notification shown")
        } catch (e: Exception) {
            Log.e(TAG, "Error showing adhan notification", e)
        }
    }
}
