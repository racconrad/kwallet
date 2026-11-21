package com.knotes.app

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.widget.ArrayAdapter
import android.widget.ListView
import android.widget.Toast

/** Picks which habit a "Un hábito" widget follows. */
class KnotesHabitWidgetConfigureActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Leaving without a choice must not leave an empty widget behind.
        setResult(RESULT_CANCELED)
        val widgetId = intent?.extras?.getInt(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) return finish()

        val habits = HabitWidgetStore.load(this)
        if (habits.isEmpty()) {
            Toast.makeText(this, "Crea un hábito en knotes y abre la app una vez.", Toast.LENGTH_LONG).show()
            return finish()
        }
        title = "Elige un hábito"
        val list = ListView(this).apply {
            adapter = ArrayAdapter(
                this@KnotesHabitWidgetConfigureActivity,
                android.R.layout.simple_list_item_1,
                habits.map { it.title },
            )
            setOnItemClickListener { _, _, position, _ ->
                val context = this@KnotesHabitWidgetConfigureActivity
                KnotesHabitWidgetProvider.choose(context, widgetId, habits[position].id)
                KnotesHabitWidgetProvider.render(context, AppWidgetManager.getInstance(context), widgetId)
                setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
                finish()
            }
        }
        setContentView(list)
    }
}
