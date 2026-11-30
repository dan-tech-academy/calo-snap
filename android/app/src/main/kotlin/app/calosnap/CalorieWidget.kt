package app.calosnap

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.NumberFormat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.abs

class CalorieWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val data = widgetData.getString("energy", null)?.split(",")
        val goal = data?.getOrNull(0)?.toIntOrNull()
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val remaining = if (data?.getOrNull(2) == today) data.getOrNull(1)?.toIntOrNull() else goal
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.calorie_widget)
            if (remaining != null) {
                views.setTextViewText(R.id.widget_value, NumberFormat.getIntegerInstance().format(abs(remaining)))
                views.setTextViewText(R.id.widget_unit, if (remaining < 0) "kcal over today" else "kcal left today")
            }
            val fraction = if (goal != null && goal > 0 && remaining != null) {
                (1f - remaining.toFloat() / goal).coerceIn(0f, 1f)
            } else {
                0f
            }
            views.setImageViewBitmap(R.id.widget_ring, energyRing(context, fraction))
            views.setOnClickPendingIntent(
                R.id.widget_root,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
            )
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    private fun energyRing(context: Context, fraction: Float): Bitmap {
        val bitmap = Bitmap.createBitmap(120, 120, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val bounds = RectF(10f, 10f, 110f, 110f)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = context.getColor(R.color.widget_accent)
            style = Paint.Style.STROKE
            strokeWidth = 15f
            strokeCap = Paint.Cap.ROUND
        }
        paint.alpha = 38
        canvas.drawOval(bounds, paint)
        if (fraction > 0f) {
            paint.alpha = 255
            canvas.drawArc(bounds, -90f, 360f * fraction, false, paint)
        }
        return bitmap
    }
}
