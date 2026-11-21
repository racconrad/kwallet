package com.knotes.app

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale

/**
 * Habit snapshot shared by the habit widgets. Flutter writes it after every
 * load; a widget tap updates it optimistically and queues the check-in in
 * [ReminderReceiver], the same queue the notification "Hecho" button uses.
 */
object HabitWidgetStore {
    private const val PREFS = "knotes_habit_widgets"
    private const val KEY_PAYLOAD = "payload"
    const val ACTION_MARK = "com.knotes.app.ACTION_HABIT_WIDGET_MARK"
    const val EXTRA_HABIT = "habit_id"

    data class Item(
        val id: String,
        val title: String,
        val color: Int,
        val days: String,
        val done: Boolean,
        val streak: Int,
        val measured: Boolean,
        val progress: String,
    ) {
        val plannedToday get() = days.isEmpty() || days.contains(isoWeekday().toString())
    }

    fun today(): String = String.format(Locale.ROOT, "%1\$tY-%1\$tm-%1\$td", Calendar.getInstance())

    private fun isoWeekday(): Int {
        val day = Calendar.getInstance().get(Calendar.DAY_OF_WEEK)
        return if (day == Calendar.SUNDAY) 7 else day - 1
    }

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun save(context: Context, json: String) = prefs(context).edit().putString(KEY_PAYLOAD, json).apply()

    private fun root(context: Context): JSONObject? = try {
        prefs(context).getString(KEY_PAYLOAD, null)?.let { JSONObject(it) }
    } catch (_: Exception) {
        null
    }

    fun load(context: Context): List<Item> {
        val root = root(context) ?: return emptyList()
        // A snapshot from an earlier day says nothing about today's check-ins.
        // shortcut: the streak stays as of that day until the app reloads it.
        val fresh = root.optString("day") == today()
        val list = root.optJSONArray("habits") ?: return emptyList()
        return (0 until list.length()).map { list.getJSONObject(it) }.map {
            Item(
                id = it.optString("id"),
                title = it.optString("title"),
                color = it.optInt("color", 0xFFC7B8FF.toInt()),
                days = it.optString("days"),
                done = fresh && it.optBoolean("done"),
                streak = it.optInt("streak"),
                measured = it.optBoolean("measured"),
                progress = if (fresh) it.optString("progress") else "",
            )
        }
    }

    /** Today's planned habits, pending first. */
    fun todayList(context: Context) = load(context).filter { it.plannedToday }.sortedBy { it.done }

    fun markDone(context: Context, habitId: String) {
        val root = root(context) ?: return
        val list = root.optJSONArray("habits") ?: return
        val today = today()
        val fresh = root.optString("day") == today
        for (i in 0 until list.length()) {
            val habit = list.getJSONObject(i)
            if (!fresh) habit.put("done", false)
            if (habit.optString("id") == habitId && !habit.optBoolean("done")) {
                habit.put("done", true)
                habit.put("streak", habit.optInt("streak") + 1)
            }
        }
        root.put("day", today)
        save(context, root.toString())
        ReminderReceiver.queueDone(context, habitId, today)
        refreshAll(context)
    }

    fun refreshAll(context: Context) {
        KnotesHabitsWidgetProvider.updateAll(context)
        KnotesHabitWidgetProvider.updateAll(context)
    }

    private fun flags() = PendingIntent.FLAG_UPDATE_CURRENT or
        (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)

    fun markIntent(context: Context, habitId: String): PendingIntent {
        val intent = Intent(context, KnotesHabitsWidgetProvider::class.java).apply {
            action = ACTION_MARK
            // A distinct data URI keeps one PendingIntent per habit.
            data = Uri.parse("knotes://habit/$habitId")
            putExtra(EXTRA_HABIT, habitId)
        }
        return PendingIntent.getBroadcast(context, habitId.hashCode(), intent, flags())
    }

    fun openApp(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = Intent.ACTION_MAIN
            addCategory(Intent.CATEGORY_LAUNCHER)
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("route", "habits")
        }
        return PendingIntent.getActivity(context, 0, intent, flags())
    }
}
