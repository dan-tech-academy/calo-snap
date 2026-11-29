package app.calosnap

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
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
            views.setOnClickPendingIntent(
                R.id.widget_root,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
            )
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
