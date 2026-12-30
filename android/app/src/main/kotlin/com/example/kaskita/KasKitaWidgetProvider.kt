package com.example.kaskita

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class KasKitaWidgetProvider : AppWidgetProvider() {
    companion object {
        const val PREFS_NAME = "kaskita_home_widget_prefs"
        const val KEY_TITLE = "widget_title"
        const val KEY_BALANCE = "widget_balance"
        const val KEY_SAFE_TEXT = "widget_safe_text"
        const val KEY_QUICK_ADD_LABEL = "widget_quick_add_label"
        const val EXTRA_QUICK_ACTION = "kaskita_quick_action"
        const val ACTION_QUICK_RECORD = "record"

        fun refreshAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, KasKitaWidgetProvider::class.java)
            )
            if (ids.isEmpty()) return
            for (widgetId in ids) {
                updateAppWidget(context, manager, widgetId)
            }
        }

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val title = prefs.getString(KEY_TITLE, "KASKITA • SALDO DOMPET")
                ?: "KASKITA • SALDO DOMPET"
            val balance = prefs.getString(KEY_BALANCE, "Rp 0") ?: "Rp 0"
            val safeText = prefs.getString(KEY_SAFE_TEXT, "Dana Aman: Rp 0")
                ?: "Dana Aman: Rp 0"
            val quickAddLabel = prefs.getString(KEY_QUICK_ADD_LABEL, "+ Catat")
                ?: "+ Catat"

            val views = RemoteViews(context.packageName, R.layout.kaskita_home_widget)
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_balance, balance)
            views.setTextViewText(R.id.widget_safe_balance, safeText)
            views.setTextViewText(R.id.widget_quick_add_btn, quickAddLabel)

            // Ketuk kartu -> buka KasKita
            val openAppIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openAppPending = PendingIntent.getActivity(
                context,
                1001,
                openAppIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, openAppPending)

            // Ketuk tombol + Catat -> langsung buka Form Transaksi
            val quickAddIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra(EXTRA_QUICK_ACTION, ACTION_QUICK_RECORD)
            }
            val quickAddPending = PendingIntent.getActivity(
                context,
                1002,
                quickAddIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_quick_add_btn, quickAddPending)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (widgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, widgetId)
        }
    }
}
