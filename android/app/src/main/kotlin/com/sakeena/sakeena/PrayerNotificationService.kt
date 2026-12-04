package com.sakeena.sakeena

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import java.text.SimpleDateFormat
import java.util.*

class PrayerNotificationService : Service() {

    private val CHANNEL_ID = "sakeena_prayer_notification"
    private val NOTIFICATION_ID = 1001
    private val handler = Handler(Looper.getMainLooper())
    private var updateRunnable: Runnable? = null
    
    // Prayer times storage (will be updated from Flutter)
    private var nextPrayerName: String = "الفجر"
    private var nextPrayerTime: Long = 0
    
    companion object {
        private var instance: PrayerNotificationService? = null
        
        fun updatePrayerInfo(context: Context, prayerName: String, prayerTimeMillis: Long) {
            instance?.let {
                it.nextPrayerName = prayerName
                it.nextPrayerTime = prayerTimeMillis
                it.showNotification()
            }
        }
        
        fun start(context: Context) {
            val intent = Intent(context, PrayerNotificationService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
        
        fun stop(context: Context) {
            context.stopService(Intent(context, PrayerNotificationService::class.java))
        }
    }

    override fun onCreate() {
        super.onCreate()
        instance = this
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, createNotification())
        startUpdating()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    // App swiped from recents: keep running and make sure every saved alarm is armed.
    override fun onTaskRemoved(rootIntent: Intent?) {
        NativeAlarms.rearmAll(this)
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        super.onDestroy()
        instance = null
        updateRunnable?.let { handler.removeCallbacks(it) }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "مواقيت الصلاة",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "إشعار دائم بوقت الصلاة القادمة"
                setShowBadge(false)
                enableVibration(false)
                setSound(null, null)
            }
            
            val notificationManager = getSystemService(NotificationManager::class.java)
            notificationManager.createNotificationChannel(channel)
        }
    }

    private fun createNotification(): Notification {
        // Create custom notification layout
        val notificationLayout = RemoteViews(packageName, R.layout.notification_prayer)
        
        // Update prayer info
        notificationLayout.setTextViewText(R.id.tv_next_prayer_label, "التالي $nextPrayerName")
        
        // Format prayer time
        if (nextPrayerTime > 0) {
            val timeFormat = SimpleDateFormat("h:mm a", Locale("ar"))
            val timeStr = timeFormat.format(Date(nextPrayerTime))
            notificationLayout.setTextViewText(R.id.tv_prayer_time, timeStr)
            
            // Calculate countdown
            val remaining = nextPrayerTime - System.currentTimeMillis()
            if (remaining > 0) {
                val hours = remaining / (1000 * 60 * 60)
                val minutes = (remaining % (1000 * 60 * 60)) / (1000 * 60)
                val seconds = (remaining % (1000 * 60)) / 1000
                val countdownStr = String.format("-%d:%02d:%02d", hours, minutes, seconds)
                notificationLayout.setTextViewText(R.id.tv_countdown, countdownStr)
            }
        } else {
            notificationLayout.setTextViewText(R.id.tv_prayer_time, "--:--")
            notificationLayout.setTextViewText(R.id.tv_countdown, "")
        }
        
        // Create pending intent to open app
        val openAppIntent = packageManager.getLaunchIntentForPackage(packageName)
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        // Create intents for action buttons
        val azkarIntent = Intent(this, MainActivity::class.java).apply {
            action = "OPEN_AZKAR"
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val azkarPendingIntent = PendingIntent.getActivity(
            this,
            1,
            azkarIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        notificationLayout.setOnClickPendingIntent(R.id.btn_azkar, azkarPendingIntent)
        
        // Build notification
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setCustomContentView(notificationLayout)
            .setCustomBigContentView(notificationLayout)
            .setContentIntent(pendingIntent)
            .setOngoing(true)
            .setAutoCancel(false)
            .setShowWhen(false)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .build()
    }

    private fun showNotification() {
        val notificationManager = getSystemService(NotificationManager::class.java)
        notificationManager.notify(NOTIFICATION_ID, createNotification())
    }

    private fun startUpdating() {
        updateRunnable = object : Runnable {
            override fun run() {
                showNotification()
                handler.postDelayed(this, 1000) // Update every second for smooth countdown
            }
        }
        handler.post(updateRunnable!!)
    }
}
