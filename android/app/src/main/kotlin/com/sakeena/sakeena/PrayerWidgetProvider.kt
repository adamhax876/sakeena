package com.sakeena.sakeena

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.util.Log
import android.widget.RemoteViews
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Home-screen widget: next prayer name and time.
 * The app saves the coming prayers (next days) here as JSON, so the widget keeps
 * showing the right prayer even when the app is closed. It refreshes itself at each prayer time.
 */
class PrayerWidgetProvider : AppWidgetProvider() {

    companion object {
        private const val TAG = "PrayerWidget"
        private const val STORE = "sakeena_widget"
        private const val KEY = "schedule"
        const val ACTION_REFRESH = "com.sakeena.ACTION_WIDGET_REFRESH"

        fun saveSchedule(context: Context, json: String) {
            context.getSharedPreferences(STORE, Context.MODE_PRIVATE).edit().putString(KEY, json).apply()
            refreshAll(context)
        }

        /** Returns (name, timeMillis) of the first prayer after [now], or null. */
        fun nextPrayer(context: Context, now: Long): Pair<String, Long>? {
            val raw = context.getSharedPreferences(STORE, Context.MODE_PRIVATE).getString(KEY, null) ?: return null
            return try {
                val arr = JSONArray(raw)
                var best: Pair<String, Long>? = null
                for (i in 0 until arr.length()) {
                    val o = arr.getJSONObject(i)
                    val t = o.getLong("time")
                    if (t > now && (best == null || t < best.second)) best = Pair(o.getString("name"), t)
                }
                best
            } catch (e: Exception) {
                Log.e(TAG, "Bad widget schedule", e)
                null
            }
        }

        fun refreshAll(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val upcoming = nextPrayer(context, System.currentTimeMillis())
            Log.d(TAG, "refreshAll: next prayer ${upcoming?.first ?: "none"} at ${upcoming?.second ?: 0}")
            val ids = mgr.getAppWidgetIds(ComponentName(context, PrayerWidgetProvider::class.java))
            if (ids.isNotEmpty()) update(context, mgr, ids)
        }

        private fun update(context: Context, mgr: AppWidgetManager, ids: IntArray) {
            val now = System.currentTimeMillis()
            val next = nextPrayer(context, now)
            val timeText = next?.let {
                SimpleDateFormat("h:mm a", Locale("ar")).format(Date(it.second))
            } ?: "افتح التطبيق مرة"
            Log.d(TAG, "next prayer: ${next?.first ?: "none"} at ${next?.second ?: 0} ($timeText)")

            val openApp = context.packageManager.getLaunchIntentForPackage(context.packageName)
            val tap = PendingIntent.getActivity(
                context, 0, openApp, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            for (id in ids) {
                val views = RemoteViews(context.packageName, R.layout.widget_prayer)
                views.setTextViewText(R.id.widget_prayer_name, next?.first ?: "--")
                views.setTextViewText(R.id.widget_prayer_time, timeText)
                views.setOnClickPendingIntent(R.id.widget_root, tap)
                mgr.updateAppWidget(id, views)
            }

            // Refresh again right after the shown prayer time (inexact is fine for a widget).
            if (next != null) {
                try {
                    val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                    val intent = Intent(context, PrayerWidgetProvider::class.java).apply { action = ACTION_REFRESH }
                    val pi = PendingIntent.getBroadcast(
                        context, 4242, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    )
                    am.set(AlarmManager.RTC, next.second + 2000, pi)
                } catch (e: Exception) {
                    Log.e(TAG, "Could not schedule widget refresh", e)
                }
            }
        }
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        update(context, appWidgetManager, appWidgetIds)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_REFRESH) refreshAll(context)
    }
}
