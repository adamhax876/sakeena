package com.sakeena.sakeena

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/** Re-arms the saved adhan alarms after a restart, app update, or clock/timezone change. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.d("BootReceiver", "Received ${intent.action}, re-arming alarms")
        NativeAlarms.rearmAll(context)
        PrayerWidgetProvider.refreshAll(context)
    }
}
