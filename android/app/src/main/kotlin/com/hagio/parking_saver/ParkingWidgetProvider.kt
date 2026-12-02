package com.hagio.parking_saver

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * 2x1 홈 화면 위젯
 *  1줄(작게): 차량 번호(길면 잘림) · 저장 날짜/시간(항상 전부 표시)
 *  2줄(크게): 층 · 구역
 *  터치: 해당 차량의 주차 위치 저장 화면 열기
 */
class ParkingWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val number = widgetData.getString("widget_number", null) ?: "parkingSaver"
        val time = widgetData.getString("widget_time", null) ?: ""
        val location = widgetData.getString("widget_location", null) ?: "차량을 추가하세요"
        val carId = widgetData.getString("car_id", null) ?: ""

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.parking_widget).apply {
                setTextViewText(R.id.widget_number, number)
                // 날짜·시간이 없으면 칸을 숨김
                if (time.isEmpty()) {
                    setViewVisibility(R.id.widget_time, View.GONE)
                } else {
                    setViewVisibility(R.id.widget_time, View.VISIBLE)
                    setTextViewText(R.id.widget_time, " · $time")
                }
                setTextViewText(R.id.widget_location, location)

                val pendingIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("parkingsaver://park?carId=$carId")
                )
                setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
