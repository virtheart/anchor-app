package com.virtheart.hostbox

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * 到点直接拉起 MainActivity。MIUI 的「后台弹出界面」、其他 ROM 的
 * 「显示在其他应用上层」都可能让这次启动生效；系统拦截时不会抛异常，
 * 同一时刻的通知仍会作为兜底出现。
 */
class ReminderLaunchReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val payload = intent.getStringExtra(ReminderLaunchScheduler.EXTRA_PAYLOAD)
        if (payload.isNullOrEmpty()) return
        val id = intent.getIntExtra(ReminderLaunchScheduler.EXTRA_ID, 0)
        val launch = Intent(context, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            )
            putExtra(ReminderLaunchScheduler.EXTRA_PAYLOAD, payload)
            putExtra(ReminderLaunchScheduler.EXTRA_ID, id)
        }
        try {
            context.startActivity(launch)
        } catch (error: Exception) {
            Log.w("AnchorReminder", "background launch failed", error)
        }
    }
}
