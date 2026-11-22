package com.knotes.app

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews

/** "Hábitos de hoy": what is left today, each row marks its habit. */
class KnotesHabitsWidgetProvider : AppWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == HabitWidgetStore.ACTION_MARK) {
            intent.getStringExtra(HabitWidgetStore.EXTRA_HABIT)?.let {
                HabitWidgetStore.markDone(context, it)
            }
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) render(context, manager, id)
    }

    companion object {
        private const val TEXT = 0xF2FFFFFF.toInt()
        private const val DONE_TEXT = 0x80FFFFFF.toInt()
        private val ROWS = intArrayOf(
            R.id.habit_row_0, R.id.habit_row_1, R.id.habit_row_2, R.id.habit_row_3, R.id.habit_row_4,
        )
        private val CHECKS = intArrayOf(
            R.id.habit_check_0, R.id.habit_check_1, R.id.habit_check_2, R.id.habit_check_3, R.id.habit_check_4,
        )
        private val TITLES = intArrayOf(
            R.id.habit_title_0, R.id.habit_title_1, R.id.habit_title_2, R.id.habit_title_3, R.id.habit_title_4,
        )
        private val METAS = intArrayOf(
            R.id.habit_meta_0, R.id.habit_meta_1, R.id.habit_meta_2, R.id.habit_meta_3, R.id.habit_meta_4,
        )

        fun render(context: Context, manager: AppWidgetManager, widgetId: Int) {
            val views = RemoteViews(context.packageName, R.layout.knotes_habits_widget)
            val items = HabitWidgetStore.todayList(context)
            val pending = items.count { !it.done }
            val theme = WidgetTheme.load(context)
            theme.paint(views, R.id.habits_shadow, R.id.habits_fill, R.id.habits_stroke, R.id.habits_progress)
            views.setTextColor(R.id.habits_label, theme.accent)
            views.setTextColor(R.id.habits_percent, if (pending == 0 && items.isNotEmpty()) theme.pop else theme.accent)
            views.setTextViewText(
                R.id.habits_percent,
                if (items.isEmpty()) "" else "${(items.size - pending) * 100 / items.size}%",
            )
            views.setTextViewText(
                R.id.habits_header,
                when {
                    items.isEmpty() -> "Sin hábitos para hoy"
                    pending == 0 -> "Todo listo hoy"
                    else -> "Faltan $pending de ${items.size}"
                },
            )
            views.setProgressBar(R.id.habits_progress, maxOf(items.size, 1), items.size - pending, false)
            for (i in ROWS.indices) {
                val item = items.getOrNull(i)
                views.setViewVisibility(ROWS[i], if (item == null) View.GONE else View.VISIBLE)
                if (item == null) continue
                views.setTextViewText(TITLES[i], item.title)
                views.setTextColor(TITLES[i], if (item.done) DONE_TEXT else TEXT)
                views.setTextViewText(METAS[i], meta(item))
                views.setImageViewResource(
                    CHECKS[i],
                    if (item.done) R.drawable.widget_habit_done else R.drawable.widget_habit_ring,
                )
                views.setInt(CHECKS[i], "setColorFilter", item.color)
                views.setContentDescription(
                    ROWS[i],
                    if (item.done) "${item.title}, hecho" else "Marcar ${item.title}",
                )
                // Amounts are typed in the app; plain habits mark right here.
                views.setOnClickPendingIntent(
                    ROWS[i],
                    if (item.measured || item.done) HabitWidgetStore.openApp(context)
                    else HabitWidgetStore.markIntent(context, item.id),
                )
            }
            val hidden = items.size - ROWS.size
            views.setViewVisibility(R.id.habits_more, if (hidden > 0) View.VISIBLE else View.GONE)
            views.setTextViewText(R.id.habits_more, "+$hidden más")
            views.setOnClickPendingIntent(R.id.habits_header_row, HabitWidgetStore.openApp(context))
            manager.updateAppWidget(widgetId, views)
        }

        fun meta(item: HabitWidgetStore.Item) = when {
            item.measured && item.progress.isNotEmpty() -> item.progress
            item.streak > 0 -> "Racha ${item.streak}"
            else -> ""
        }

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, KnotesHabitsWidgetProvider::class.java))
            for (id in ids) render(context, manager, id)
        }
    }
}
