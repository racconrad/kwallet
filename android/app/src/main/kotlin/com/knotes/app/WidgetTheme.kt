package com.knotes.app

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Color
import android.os.Build
import android.view.View
import android.widget.RemoteViews

/** The app palette and widget background setting, as Flutter last synced them. */
data class WidgetTheme(
    val accent: Int,
    val pop: Int,
    val card: Int,
    val chip: Int,
    val bgMode: String,
) {
    /**
     * Paints a widget whose root stacks tinted shadow, fill and stroke images,
     * the app's hard-shadow card. Tinting images keeps the rounded corners on
     * every API level.
     */
    fun paint(views: RemoteViews, shadow: Int, fill: Int, stroke: Int, progress: Int? = null) {
        val visibility = if (bgMode == "transparent") View.GONE else View.VISIBLE
        for (id in intArrayOf(shadow, fill, stroke)) views.setViewVisibility(id, visibility)
        views.setInt(shadow, "setColorFilter", shadowOf(accent))
        views.setInt(fill, "setColorFilter", card)
        views.setInt(stroke, "setColorFilter", accent)
        if (progress != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            views.setColorStateList(progress, "setProgressTintList", ColorStateList.valueOf(accent))
        }
    }

    companion object {
        fun load(context: Context): WidgetTheme {
            val prefs = context.getSharedPreferences(KnotesPetWidgetProvider.PREFS_NAME, Context.MODE_PRIVATE)
            val palette = (prefs.getString(KnotesPetWidgetProvider.KEY_THEME_PALETTE, "iris") ?: "iris").lowercase()
            val bgMode = (prefs.getString(KnotesPetWidgetProvider.KEY_WIDGET_BG_MODE, "default") ?: "default").lowercase()
            val custom = prefs.getInt(KnotesPetWidgetProvider.KEY_WIDGET_BG_COLOR, 0)
            // Mirrors KnotesPalette dark accents/pops in lib/core/theme/knotes_palette.dart.
            val (accent, pop, card, chip) = when (palette) {
                "forest" -> Quad(0xFFB2D39C, 0xFFFFB59A, 0xFF212722, R.drawable.widget_chip_accent_forest)
                "ember" -> Quad(0xFFFFB59A, 0xFFA9C4FF, 0xFF291E19, R.drawable.widget_chip_accent_ember)
                "ocean" -> Quad(0xFFAAC7FF, 0xFFFFB0CB, 0xFF191F29, R.drawable.widget_chip_accent_ocean)
                "plum" -> Quad(0xFFD9B7ED, 0xFF8EE0D4, 0xFF281F2C, R.drawable.widget_chip_accent_plum)
                "rose" -> Quad(0xFFF1B3C7, 0xFFB4C6FF, 0xFF2C1E23, R.drawable.widget_chip_accent_rose)
                "gold" -> Quad(0xFFE9CB81, 0xFFD2BBFF, 0xFF2C261A, R.drawable.widget_chip_accent_gold)
                else -> Quad(0xFFC7B8FF, 0xFFFFB38A, 0xFF1C1929, R.drawable.widget_chip_accent_iris)
            }
            return WidgetTheme(
                accent = accent.toInt(),
                pop = pop.toInt(),
                card = if (bgMode == "color" && custom != 0) custom else card.toInt(),
                chip = chip,
                bgMode = bgMode,
            )
        }
    }

    private fun shadowOf(color: Int): Int {
        val hsv = FloatArray(3)
        Color.colorToHSV(color, hsv)
        // Same tone as KnotesTheme.hardShadow in dark mode.
        return Color.HSVToColor(floatArrayOf(hsv[0], .6f, .42f))
    }

    private data class Quad(val accent: Long, val pop: Long, val card: Long, val chip: Int)
}
