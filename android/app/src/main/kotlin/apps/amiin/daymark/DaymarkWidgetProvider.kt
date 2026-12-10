package apps.amiin.daymark

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * The Daymark home screen widget: today's challenge, the day count and
 * whether the photo is done. The app writes the text; this just shows it.
 */
class DaymarkWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.daymark_widget).apply {
                // Tapping the widget opens the app.
                val openApp = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
                setOnClickPendingIntent(R.id.widget_root, openApp)

                setTextViewText(R.id.widget_title, widgetData.getString("daymark_title", "Daymark"))
                setTextViewText(R.id.widget_subtitle, widgetData.getString("daymark_subtitle", "Open the app to start"))
                setTextViewText(R.id.widget_status, widgetData.getString("daymark_status", "Tap to open"))

                val streak = widgetData.getString("daymark_streak", "") ?: ""
                setTextViewText(R.id.widget_streak, streak)
                setViewVisibility(R.id.widget_streak, if (streak.isEmpty()) View.GONE else View.VISIBLE)
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
