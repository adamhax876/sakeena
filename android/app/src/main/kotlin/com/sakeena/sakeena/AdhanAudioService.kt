package com.sakeena.sakeena

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.util.Log
import androidx.core.app.NotificationCompat

/**
 * Native Android Service for playing Adhan and Quran audio.
 * Uses MediaPlayer with AUDIO_USAGE_ALARM to ensure audio is not interrupted
 * by system events like notifications, volume changes, or screen interactions.
 */
class AdhanAudioService : Service() {

    companion object {
        private const val TAG = "AdhanAudioService"
        private const val CHANNEL_ID = "adhan_audio_service_channel"
        private const val NOTIFICATION_ID = 2001
        
        const val ACTION_PLAY_ADHAN = "com.sakeena.ACTION_PLAY_ADHAN"
        const val ACTION_PLAY_BROADCAST = "com.sakeena.ACTION_PLAY_BROADCAST"
        const val ACTION_PLAY_PRE_MAGHRIB_QURAN = "com.sakeena.ACTION_PLAY_PRE_MAGHRIB_QURAN"
        const val ACTION_PLAY_IFTAR_CANNON = "com.sakeena.ACTION_PLAY_IFTAR_CANNON"
        const val ACTION_STOP = "com.sakeena.ACTION_STOP"
        const val EXTRA_MUEZZIN_ID = "muezzin_id"
        
        private var instance: AdhanAudioService? = null
        
        fun playAdhan(context: Context, muezzinId: String) {
            val intent = Intent(context, AdhanAudioService::class.java).apply {
                action = ACTION_PLAY_ADHAN
                putExtra(EXTRA_MUEZZIN_ID, muezzinId)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
        
        fun playMorningBroadcast(context: Context) {
            val intent = Intent(context, AdhanAudioService::class.java).apply {
                action = ACTION_PLAY_BROADCAST
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
        
        fun playPreMaghribQuran(context: Context) {
            val intent = Intent(context, AdhanAudioService::class.java).apply {
                action = ACTION_PLAY_PRE_MAGHRIB_QURAN
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
        
        fun playIftarCannon(context: Context) {
            val intent = Intent(context, AdhanAudioService::class.java).apply {
                action = ACTION_PLAY_IFTAR_CANNON
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }
        
        fun stop(context: Context) {
            val intent = Intent(context, AdhanAudioService::class.java).apply {
                action = ACTION_STOP
            }
            context.startService(intent)
        }
        
        fun isPlaying(): Boolean {
            return instance?.mediaPlayer?.isPlaying == true
        }
    }

    private var mediaPlayer: MediaPlayer? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var audioManager: AudioManager? = null
    
    override fun onCreate() {
        super.onCreate()
        instance = this
        createNotificationChannel()
        audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        
        // Acquire wake lock to keep CPU running during audio playback
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = powerManager.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "sakeena:AdhanAudioWakeLock"
        )
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_PLAY_ADHAN -> {
                val muezzinId = intent.getStringExtra(EXTRA_MUEZZIN_ID) ?: "refaat"
                playAudio("adhan", muezzinId)
            }
            ACTION_PLAY_BROADCAST -> {
                playAudio("broadcast", null)
            }
            ACTION_PLAY_PRE_MAGHRIB_QURAN -> {
                playAudio("pre_maghrib_quran", null)
            }
            ACTION_PLAY_IFTAR_CANNON -> {
                playAudio("iftar_cannon", null)
            }
            ACTION_STOP -> {
                stopAudio()
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
            }
        }
        return START_NOT_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        super.onDestroy()
        instance = null
        stopAudio()
        try {
            wakeLock?.let {
                if (it.isHeld) {
                    it.release()
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error releasing wake lock in onDestroy", e)
        }
    }

    private var currentAudioType: String? = null
    
    private fun playAudio(type: String, muezzinId: String?) {
        Log.d(TAG, "playAudio called: type=$type, muezzin=$muezzinId")
        
        currentAudioType = type
        
        // Stop any currently playing audio (without fade for quick transition)
        mediaPlayer?.apply {
            if (isPlaying) {
                stop()
            }
            release()
        }
        mediaPlayer = null
        
        // Acquire wake lock
        wakeLock?.acquire(30 * 60 * 1000L) // 30 minutes max
        
        try {
            // Show foreground notification first
            startForeground(NOTIFICATION_ID, createNotification(type))
            
            mediaPlayer = MediaPlayer().apply {
                // Set audio attributes for ALARM usage - highest priority
                val audioAttributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
                setAudioAttributes(audioAttributes)
                
                // Get the raw resource ID
                val resId = when (type) {
                    "broadcast" -> resources.getIdentifier("morning_broadcast", "raw", packageName)
                    "pre_maghrib_quran" -> resources.getIdentifier("pre_maghrib_quran", "raw", packageName)
                    "iftar_cannon" -> resources.getIdentifier("iftar_cannon", "raw", packageName)
                    "adhan" -> {
                        val resourceName = "${muezzinId}_adhan"
                        resources.getIdentifier(resourceName, "raw", packageName)
                    }
                    else -> 0
                }
                
                if (resId == 0) {
                    Log.e(TAG, "Resource not found for type=$type, muezzin=$muezzinId")
                    stopForeground(STOP_FOREGROUND_REMOVE)
                    stopSelf()
                    return@apply
                }
                
                Log.d(TAG, "Playing resource ID: $resId")
                
                // Open the raw resource
                val afd = resources.openRawResourceFd(resId)
                setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
                
                // Set completion listener
                setOnCompletionListener {
                    Log.d(TAG, "Audio playback completed for type: $currentAudioType")
                    
                    // For iftar_cannon, DON'T stop service - Adhan will follow in 10 seconds
                    // Keep service running to avoid restart overhead
                    if (currentAudioType == "iftar_cannon") {
                        Log.d(TAG, "Iftar cannon completed - keeping service running for Adhan")
                        // Just remove the notification, but keep service alive for 15 seconds
                        stopForeground(STOP_FOREGROUND_REMOVE)
                        // Schedule auto-stop after 15 seconds if no new audio starts
                        android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                            if (currentAudioType == "iftar_cannon" && !(mediaPlayer?.isPlaying ?: false)) {
                                Log.d(TAG, "Auto-stopping service after iftar cannon timeout")
                                stopSelf()
                            }
                        }, 15000)
                    } else {
                        stopForeground(STOP_FOREGROUND_REMOVE)
                        stopSelf()
                    }
                }
                
                // Set error listener
                setOnErrorListener { _, what, extra ->
                    Log.e(TAG, "MediaPlayer error: what=$what, extra=$extra")
                    stopForeground(STOP_FOREGROUND_REMOVE)
                    stopSelf()
                    true
                }
                
                // Prepare and start playing
                prepare()
                start()
                Log.d(TAG, "Audio playback started")
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error playing audio", e)
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
        }
    }

    private fun stopAudio() {
        try {
            mediaPlayer?.apply {
                if (isPlaying) {
                    stop()
                }
                release()
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error stopping audio", e)
        }
        mediaPlayer = null
        
        try {
            wakeLock?.let {
                if (it.isHeld) {
                    it.release()
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error releasing wake lock", e)
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "تشغيل الأذان",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "إشعار عند تشغيل الأذان أو إذاعة القرآن"
                setShowBadge(false)
                enableVibration(false)
                setSound(null, null)
            }
            
            val notificationManager = getSystemService(NotificationManager::class.java)
            notificationManager.createNotificationChannel(channel)
        }
    }

    private fun createNotification(type: String): Notification {
        val title = when (type) {
            "broadcast" -> "إذاعة القرآن الكريم 📻"
            "pre_maghrib_quran" -> "قرآن قبل المغرب 🎙️"
            "iftar_cannon" -> "مدفع الإفطار 💥"
            else -> "الأذان 🕌"
        }
        val text = when (type) {
            "broadcast" -> "جاري تشغيل تلاوة الشيخ محمد رفعت"
            "pre_maghrib_quran" -> "تلاوة للشيخ محمد رفعت"
            "iftar_cannon" -> "مدفع الإفطاااار!"
            else -> "جاري تشغيل الأذان"
        }
        
        // Create stop action intent
        val stopIntent = Intent(this, AdhanAudioService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPendingIntent = PendingIntent.getService(
            this,
            0,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        // Create open app intent
        val openIntent = packageManager.getLaunchIntentForPackage(packageName)
        val openPendingIntent = PendingIntent.getActivity(
            this,
            1,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(openPendingIntent)
            .setOngoing(true)
            .setAutoCancel(false)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .addAction(android.R.drawable.ic_media_pause, "إيقاف", stopPendingIntent)
            .build()
    }
    
    /**
     * Fade out audio over 1.5 seconds before stopping
     */
    private fun fadeOutAndStop(mp: MediaPlayer) {
        val fadeOutDuration = 1500L // 1.5 seconds
        val fadeOutStep = 50L // Update every 50ms
        val steps = (fadeOutDuration / fadeOutStep).toInt()
        var currentStep = 0
        
        val handler = android.os.Handler(android.os.Looper.getMainLooper())
        val fadeRunnable = object : Runnable {
            override fun run() {
                try {
                    if (currentStep < steps && mp.isPlaying) {
                        val volume = 1.0f - (currentStep.toFloat() / steps.toFloat())
                        mp.setVolume(volume, volume)
                        currentStep++
                        handler.postDelayed(this, fadeOutStep)
                    } else {
                        // Fade complete, stop and release
                        if (mp.isPlaying) {
                            mp.stop()
                        }
                        mp.release()
                        mediaPlayer = null
                        Log.d(TAG, "Fade out complete, audio stopped")
                    }
                } catch (e: Exception) {
                    Log.e(TAG, "Error during fade out", e)
                    try {
                        mp.release()
                    } catch (ex: Exception) {
                        // Ignore
                    }
                    mediaPlayer = null
                }
            }
        }
        handler.post(fadeRunnable)
    }
}

