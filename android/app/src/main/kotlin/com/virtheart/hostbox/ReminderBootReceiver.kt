package com.virtheart.hostbox

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** 重启或改时间后，精确闹钟会被系统清空，需要按落盘的列表重新排。 */
class ReminderBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_LOCKED_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON" ->
                ReminderLaunchScheduler.reschedule(context)
        }
    }
}
