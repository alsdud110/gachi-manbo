package com.gachimanbo.app

import android.app.Activity
import android.app.AlertDialog
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import es.antonborri.home_widget.HomeWidgetPlugin

/** 위젯을 놓을 때·길게 눌러 다시 고를 때 보여줄 그룹을 고르는 창. */
class GroupWidgetConfigActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val widgetId = intent?.extras?.getInt(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
            ?: AppWidgetManager.INVALID_APPWIDGET_ID
        setResult(RESULT_CANCELED, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
        if (widgetId == AppWidgetManager.INVALID_APPWIDGET_ID) return finish()

        val groups = GroupWidgetProvider.snapshot(HomeWidgetPlugin.getData(this))?.optJSONArray("groups")
        val ids = (0 until (groups?.length() ?: 0)).map { groups!!.getJSONObject(it).optString("id") }
        val names = (0 until (groups?.length() ?: 0)).map { groups!!.getJSONObject(it).optString("name") }.toTypedArray()

        val dialog = AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert).setTitle("보여줄 그룹")
        if (names.isEmpty()) {
            dialog.setMessage("같이만보 앱을 열어 그룹을 만들거나 들어간 뒤 다시 골라 주세요.").setPositiveButton("확인") { _, _ -> done(widgetId) }
        } else {
            val current = ids.indexOf(GroupWidgetProvider.choices(this).getString("w$widgetId", null))
            dialog.setSingleChoiceItems(names, current) { d, which ->
                GroupWidgetProvider.choices(this).edit().putString("w$widgetId", ids[which]).apply()
                d.dismiss()
                done(widgetId)
            }
        }
        dialog.setOnCancelListener { finish() }.show()
    }

    private fun done(widgetId: Int) {
        GroupWidgetProvider.refreshAll(this)
        setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId))
        finish()
    }
}
