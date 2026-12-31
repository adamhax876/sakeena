package com.sakeena.sakeena

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.util.Log
import org.json.JSONObject

/**
 * One place for all native alarms. Every alarm is also saved in SharedPreferences
 * so BootReceiver can re-arm it after a restart, without opening the app.
 */
object NativeAlarms {
    private const val TAG = "NativeAlarms"
    private const val STORE = "sakeena_native_alarms"
    private const val DAY_MILLIS = 24L * 60L * 60L * 1000L

    private fun pendingIntent(
        context: Context,
        action: String,
        requestCode: Int,
        ramadan: Boolean = false,
        title: String? = null,
        body: String? = null
    ): PendingIntent {
        val intent = Intent(context, AdhanAlarmReceiver::class.java).apply {
            this.action = action
            putExtra(AdhanAlarmReceiver.EXTRA_ALARM_ID, requestCode)
            putExtra(AdhanAlarmReceiver.EXTRA_IS_RAMADAN, ramadan)
            if (title != null) putExtra(AdhanAlarmReceiver.EXTRA_TITLE, title)
            if (body != null) putExtra(AdhanAlarmReceiver.EXTRA_BODY, body)
        }
        return PendingIntent.getBroadcast(
            context, requestCode, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    /** Arms the alarm only. Does not touch the store (used by BootReceiver). */
    fun arm(
        context: Context,
        action: String,
        requestCode: Int,
        timeMillis: Long,
        ramadan: Boolean = false,
        title: String? = null,
        body: String? = null
    ): Boolean {
        return try {
            val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pi = pendingIntent(context, action, requestCode, ramadan, title, body)
            // setAlarmClock needs no exact-alarm permission and is exempt from Doze.
            am.setAlarmClock(AlarmManager.AlarmClockInfo(timeMillis, pi), pi)
            true
        } catch (e: Exception) {
            Log.e(TAG, "Error arming alarm $requestCode", e)
            false
        }
    }

    fun schedule(
        context: Context,
        action: String,
        requestCode: Int,
        timeMillis: Long,
        ramadan: Boolean = false,
        title: String? = null,
        body: String? = null,
        repeatDays: Int = 0
    ): Boolean {
        val ok = arm(context, action, requestCode, timeMillis, ramadan, title, body)
        if (ok) {
            val prefs = context.getSharedPreferences(STORE, Context.MODE_PRIVATE)
            val json = JSONObject()
                .put("action", action)
                .put("time", timeMillis)
                .put("ramadan", ramadan)
            if (title != null) json.put("title", title)
            if (body != null) json.put("body", body)
            if (repeatDays > 0) json.put("repeatDays", repeatDays)
            prefs.edit().putString(requestCode.toString(), json.toString()).apply()
        }
        return ok
    }

    /**
     * After a repeating reminder fires, arm its next occurrence from the saved
     * entry, so the reminder keeps working even when the app is never opened.
     * One-shot alarms are dropped from the store instead.
     */
    fun rescheduleFromSaved(context: Context, requestCode: Int) {
        try {
            val prefs = context.getSharedPreferences(STORE, Context.MODE_PRIVATE)
            val saved = prefs.getString(requestCode.toString(), null) ?: return
            val json = JSONObject(saved)
            val repeatDays = json.optInt("repeatDays", 0)
            if (repeatDays <= 0) {
                prefs.edit().remove(requestCode.toString()).apply()
                return
            }
            var next = json.getLong("time") + repeatDays * DAY_MILLIS
            val now = System.currentTimeMillis()
            while (next <= now) next += repeatDays * DAY_MILLIS
            val action = json.getString("action")
            val title = json.optString("title", null)
            val body = json.optString("body", null)
            val ramadan = json.optBoolean("ramadan", false)
            if (arm(context, action, requestCode, next, ramadan, title, body)) {
                json.put("time", next)
                prefs.edit().putString(requestCode.toString(), json.toString()).apply()
                Log.d(TAG, "Re-armed reminder $requestCode for $next")
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error re-arming reminder $requestCode", e)
        }
    }

    fun cancel(context: Context, requestCode: Int) {
        try {
            val prefs = context.getSharedPreferences(STORE, Context.MODE_PRIVATE)
            val saved = prefs.getString(requestCode.toString(), null)
            val action = saved?.let { JSONObject(it).optString("action") }
            if (!action.isNullOrEmpty()) {
                val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                // Must use the same action as when scheduling, or the PendingIntent does not match.
                am.cancel(pendingIntent(context, action, requestCode))
            }
            prefs.edit().remove(requestCode.toString()).apply()
        } catch (e: Exception) {
            Log.e(TAG, "Error cancelling alarm $requestCode", e)
        }
    }

    /** Re-arm every saved alarm that is still in the future. */
    fun rearmAll(context: Context) {
        val prefs = context.getSharedPreferences(STORE, Context.MODE_PRIVATE)
        val now = System.currentTimeMillis()
        val editor = prefs.edit()
        for ((key, value) in prefs.all) {
            try {
                val json = JSONObject(value as String)
                val time = json.getLong("time")
                if (time > now) {
                    arm(
                        context,
                        json.getString("action"),
                        key.toInt(),
                        time,
                        json.optBoolean("ramadan", false),
                        json.optString("title", null),
                        json.optString("body", null)
                    )
                } else {
                    editor.remove(key)
                }
            } catch (e: Exception) {
                Log.e(TAG, "Bad saved alarm $key", e)
                editor.remove(key)
            }
        }
        editor.apply()
    }
}
