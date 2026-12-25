package com.gachimanbo.app

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.text.NumberFormat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/** 같이만보 그룹 위젯(A안). 앱(lib/data/home_widgets.dart)이 마지막으로 연 때 저장한 값을 그린다. */
class GroupWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        for (id in appWidgetIds) appWidgetManager.updateAppWidget(id, render(context, id, widgetData))
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        val e = choices(context).edit()
        appWidgetIds.forEach { e.remove("w$it") }
        e.apply()
    }

    companion object {
        private const val ACCENT = 0xFFB8F04A.toInt()
        private const val FAINT = 0xFF8C918A.toInt()

        /** 위젯마다 고른 그룹 id ("w<위젯 id>"). */
        fun choices(context: Context): SharedPreferences = context.getSharedPreferences("group_widget", Context.MODE_PRIVATE)

        fun refreshAll(context: Context) {
            val m = AppWidgetManager.getInstance(context)
            val ids = m.getAppWidgetIds(ComponentName(context, GroupWidgetProvider::class.java))
            val data = HomeWidgetPlugin.getData(context)
            for (id in ids) m.updateAppWidget(id, render(context, id, data))
        }

        fun snapshot(data: SharedPreferences): JSONObject? = data.getString("gachi", null)?.let { runCatching { JSONObject(it) }.getOrNull() }

        private fun kstDay(): String = SimpleDateFormat("yyyy-MM-dd", Locale.US).apply { timeZone = TimeZone.getTimeZone("Asia/Seoul") }.format(Date())

        private fun comma(n: Int) = NumberFormat.getIntegerInstance(Locale.KOREA).format(n)

        fun render(context: Context, widgetId: Int, data: SharedPreferences): RemoteViews {
            val v = RemoteViews(context.packageName, R.layout.group_widget)
            val snap = snapshot(data)
            val groups = snap?.optJSONArray("groups")
            val chosen = choices(context).getString("w$widgetId", null)
            var group: JSONObject? = null
            if (groups != null) {
                for (i in 0 until groups.length()) if (groups.getJSONObject(i).optString("id") == chosen) group = groups.getJSONObject(i)
                if (group == null && groups.length() > 0) group = groups.getJSONObject(0)
            }
            if (snap == null || !snap.optBoolean("signedIn")) return message(context, v, "로그인하면\n보여요", "눌러서 앱 열기")
            if (group == null) return message(context, v, "그룹을\n골라 주세요", "위젯을 길게 눌러 다시 고르기")

            // 저장한 날이 지났으면(자정 뒤 앱을 아직 안 열었으면) 오늘 숫자는 0이다.
            val fresh = snap.optString("day") == kstDay()
            val steps = if (fresh) snap.optInt("steps") else 0
            val done = if (fresh) group.optInt("done") else 0
            val goal = group.optInt("goal").coerceAtLeast(1)
            val linked = snap.optBoolean("linked")
            v.setViewVisibility(R.id.count_row, View.VISIBLE)
            v.setViewVisibility(R.id.message, View.GONE)
            v.setTextViewText(R.id.name, group.optString("name"))
            v.setTextViewText(R.id.updated, if (fresh) SimpleDateFormat("HH:mm", Locale.KOREA).format(Date(snap.optLong("updated"))) + " 기준" else "")
            v.setTextViewText(R.id.done, done.toString())
            v.setTextColor(R.id.done, if (done > 0) ACCENT else FAINT)
            v.setTextViewText(R.id.total, " / ${group.optInt("total")}")
            v.setProgressBar(R.id.progress, 1000, (steps * 1000L / goal).toInt().coerceIn(0, 1000), false)
            v.setTextViewText(R.id.mine, if (linked) "나 ${comma(steps)}보" else "걸음 연동 전")
            v.setTextViewText(R.id.left, if (!linked) "" else if (steps >= goal) "오늘 달성" else "${comma(goal - steps)} 남음")
            v.setTextColor(R.id.left, if (steps >= goal) ACCENT else FAINT)
            val uri = Uri.parse("gachimanbo://group?id=${Uri.encode(group.optString("id"))}&homeWidget")
            v.setOnClickPendingIntent(R.id.root, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, uri))
            return v
        }

        private fun message(context: Context, v: RemoteViews, title: String, caption: String): RemoteViews {
            v.setTextViewText(R.id.name, "같이만보")
            v.setTextViewText(R.id.updated, "")
            v.setViewVisibility(R.id.count_row, View.GONE)
            v.setViewVisibility(R.id.message, View.VISIBLE)
            v.setTextViewText(R.id.message, title)
            v.setViewVisibility(R.id.progress, View.GONE)
            v.setTextViewText(R.id.mine, caption)
            v.setTextViewText(R.id.left, "")
            v.setOnClickPendingIntent(R.id.root, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))
            return v
        }
    }
}
