package com.knotes.app

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews

/** "Un hábito": one big check for the habit chosen when placing it. */
class KnotesHabitWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) render(context, manager, id)
    }

    override fun onDeleted(context: Context, ids: IntArray) {
        val editor = prefs(context).edit()
        for (id in ids) editor.remove(key(id))
        editor.apply()
    }

    companion object {
        private const val PREFS = "knotes_habit_widget_choice"
        private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        private fun key(widgetId: Int) = "habit_$widgetId"

        fun choose(context: Context, widgetId: Int, habitId: String) =
            prefs(context).edit().putString(key(widgetId), habitId).apply()

        fun render(context: Context, manager: AppWidgetManager, widgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.knotes_habit_widget)
            val chosen = prefs(context).getString(key(widgetId), null)
            val item = HabitWidgetStore.load(context).firstOrNull { it.id == chosen }
            val open = HabitWidgetStore.openApp(context)
            val theme = WidgetTheme.load(context)
            theme.paint(views, R.id.habit_widget_shadow, R.id.habit_widget_fill, R.id.habit_widget_stroke)
            views.setInt(R.id.habit_widget_meta, "setBackgroundResource", theme.chip)
            views.setTextColor(R.id.habit_widget_meta, theme.accent)
            views.setOnClickPendingIntent(R.id.habit_widget_root, open)
            if (item == null) {
                views.setTextViewText(R.id.habit_widget_title, "Hábito no encontrado")
                views.setTextViewText(R.id.habit_widget_meta, "Toca para abrir knotes")
                views.setImageViewResource(R.id.habit_widget_check, R.drawable.widget_habit_ring)
                views.setOnClickPendingIntent(R.id.habit_widget_check, open)
                manager.updateAppWidget(widgetId, views)
                return
            }
            views.setTextViewText(R.id.habit_widget_title, item.title)
            views.setTextViewText(
                R.id.habit_widget_meta,
                when {
                    !item.plannedToday && !item.done -> "Descanso hoy · racha ${item.streak}"
                    item.done -> "Hecho · racha ${item.streak}"
                    item.measured && item.progress.isNotEmpty() -> item.progress
                    else -> "Pendiente · racha ${item.streak}"
                },
            )
            views.setImageViewResource(
                R.id.habit_widget_check,
                if (item.done) R.drawable.widget_habit_done else R.drawable.widget_habit_ring,
            )
            views.setInt(R.id.habit_widget_check, "setColorFilter", item.color)
            // A done habit wears its own colour on the card edge.
            if (item.done) views.setInt(R.id.habit_widget_stroke, "setColorFilter", item.color)
            views.setContentDescription(
                R.id.habit_widget_check,
                if (item.done) "${item.title}, hecho" else "Marcar ${item.title}",
            )
            views.setOnClickPendingIntent(
                R.id.habit_widget_check,
                if (item.measured || item.done) open else HabitWidgetStore.markIntent(context, item.id),
            )
            manager.updateAppWidget(widgetId, views)
        }

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, KnotesHabitWidgetProvider::class.java))
            for (id in ids) render(context, manager, id)
        }
    }
}
