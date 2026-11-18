package com.virtheart.hostbox

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/**
 * 与 flutter_local_notifications 并排的一套“拉起 Activity”闹钟。
 *
 * 全屏通知只会在锁屏 / 息屏时拉起页面；屏幕解锁或停留在其他 App 时，
 * Android 只会显示 heads-up。这里用同一时刻的精确闹钟直接 startActivity，
 * 让用户在任何界面都能被提醒页接管；被系统拦截时仍由通知兜底。
 */
object ReminderLaunchScheduler {
    const val EXTRA_PAYLOAD = "anchor_reminder_payload"
    const val EXTRA_ID = "anchor_reminder_id"

    private const val ACTION_LAUNCH = "com.virtheart.hostbox.action.LAUNCH_REMINDER"
    private const val PREFS = "anchor_launch_alarms"
    private const val KEY_ALARMS = "alarms"

    fun scheduleAll(context: Context, alarms: List<Map<String, Any?>>) {
        cancelAll(context)
        for (raw in alarms) {
            val id = (raw["id"] as? Number)?.toInt() ?: continue
            val whenMillis = (raw["when"] as? Number)?.toLong() ?: continue
            val payload = raw["payload"] as? String ?: continue
            scheduleAt(context, id, whenMillis, payload)
        }
    }

    /** 单条排期，同时落盘，进程被杀或重启后还能恢复。 */
    fun scheduleAt(context: Context, id: Int, whenMillis: Long, payload: String) {
        if (whenMillis <= System.currentTimeMillis() || payload.isEmpty()) return
        scheduleOne(context, id, whenMillis, payload)
        val next = JSONArray()
        var replaced = false
        try {
            val array = JSONArray(prefs(context).getString(KEY_ALARMS, "[]"))
            for (index in 0 until array.length()) {
                val item = array.optJSONObject(index) ?: continue
                if (item.optInt("id", 0) == id) {
                    next.put(entry(id, whenMillis, payload))
                    replaced = true
                } else {
                    next.put(item)
                }
            }
        } catch (_: Exception) {
            // 旧数据损坏时直接用新列表覆盖。
        }
        if (!replaced) next.put(entry(id, whenMillis, payload))
        prefs(context).edit().putString(KEY_ALARMS, next.toString()).apply()
    }

    fun cancelAll(context: Context) {
        val raw = prefs(context).getString(KEY_ALARMS, null)
        if (raw != null) {
            val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            try {
                val array = JSONArray(raw)
                for (index in 0 until array.length()) {
                    val item = array.optJSONObject(index) ?: continue
                    manager.cancel(pendingIntent(context, item.optInt("id", 0), ""))
                }
            } catch (_: Exception) {
                // 存的内容损坏时直接清空即可，下一次同步会重新排。
            }
        }
        prefs(context).edit().remove(KEY_ALARMS).apply()
    }

    fun cancelOne(context: Context, id: Int) {
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        manager.cancel(pendingIntent(context, id, ""))
        val raw = prefs(context).getString(KEY_ALARMS, null) ?: return
        try {
            val array = JSONArray(raw)
            val next = JSONArray()
            for (index in 0 until array.length()) {
                val item = array.optJSONObject(index) ?: continue
                if (item.optInt("id", 0) != id) next.put(item)
            }
            prefs(context).edit().putString(KEY_ALARMS, next.toString()).apply()
        } catch (_: Exception) {
            // 同上：损坏时交给下一次完整同步覆盖。
        }
    }

    fun reschedule(context: Context) {
        val raw = prefs(context).getString(KEY_ALARMS, null) ?: return
        val entries = mutableListOf<Triple<Int, Long, String>>()
        try {
            val array = JSONArray(raw)
            for (index in 0 until array.length()) {
                val item = array.optJSONObject(index) ?: continue
                entries.add(
                    Triple(
                        item.optInt("id", 0),
                        item.optLong("when", 0),
                        item.optString("payload", "")
                    )
                )
            }
        } catch (_: Exception) {
            prefs(context).edit().remove(KEY_ALARMS).apply()
            return
        }
        cancelAll(context)
        for ((id, whenMillis, payload) in entries) {
            scheduleAt(context, id, whenMillis, payload)
        }
    }

    private fun scheduleOne(context: Context, id: Int, whenMillis: Long, payload: String) {
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pending = pendingIntent(context, id, payload)
        try {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S || manager.canScheduleExactAlarms()) {
                manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, whenMillis, pending)
            } else {
                manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, whenMillis, pending)
            }
        } catch (_: SecurityException) {
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, whenMillis, pending)
        }
    }

    private fun entry(id: Int, whenMillis: Long, payload: String) = JSONObject()
        .put("id", id)
        .put("when", whenMillis)
        .put("payload", payload)

    private fun prefs(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    private fun pendingIntent(
        context: Context,
        id: Int,
        payload: String
    ): PendingIntent {
        val intent = Intent(context, ReminderLaunchReceiver::class.java).apply {
            action = ACTION_LAUNCH
            putExtra(EXTRA_ID, id)
            putExtra(EXTRA_PAYLOAD, payload)
        }
        return PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}
