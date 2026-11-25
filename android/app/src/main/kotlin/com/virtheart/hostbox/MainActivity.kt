package com.virtheart.hostbox

import android.app.Activity
import android.app.ActivityManager
import android.app.AlarmManager
import android.app.AppOpsManager
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.os.Process
import android.provider.OpenableColumns
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity() {
    private var pendingResult: MethodChannel.Result? = null
    private var launchChannel: MethodChannel? = null
    private var pendingLaunch: Map<String, Any?>? = null
    private var xiaomiAccountBridge: XiaomiAccountBridge? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // 冷启动时先把提醒 payload 收好，Dart 初始化完成后主动来取。
        pendingLaunch = readLaunchIntent(intent)
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val launch = readLaunchIntent(intent) ?: return
        val channel = launchChannel
        if (channel != null) {
            channel.invokeMethod("launchReminder", launch)
        } else {
            pendingLaunch = launch
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        xiaomiAccountBridge = XiaomiAccountBridge(
            activity = this,
            messenger = flutterEngine.dartExecutor.binaryMessenger,
        )
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "anchor_app/files")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickFile" -> openFilePicker(result)
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "anchor_app/background")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(backgroundStatus())
                    "openAutostartSettings" -> result.success(openAutostartSettings())
                    "openBatterySettings" -> result.success(openBatterySettings())
                    "openAppSettings" -> result.success(
                        startFirstActivity(listOf(appDetailsIntent()))
                    )
                    "openBackgroundSettings" -> result.success(
                        openBackgroundSettings()
                    )
                    "openBackgroundPopupSettings" -> result.success(
                        openBackgroundPopupSettings()
                    )
                    "overlayStatus" -> result.success(canDrawOverlays())
                    "openOverlaySettings" -> result.success(
                        openOverlaySettings()
                    )
                    "fullScreenStatus" -> result.success(canUseFullScreenIntent())
                    "openFullScreenIntentSettings" -> result.success(
                        openFullScreenIntentSettings()
                    )
                    "exactAlarmStatus" -> result.success(canScheduleExactAlarms())
                    "openExactAlarmSettings" -> result.success(
                        openExactAlarmSettings()
                    )
                    "startAlarmSound" -> {
                        startAlarmSound(call.argument<String>("resource"))
                        result.success(true)
                    }
                    "stopAlarmSound" -> {
                        stopAlarmSound()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "anchor_app/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "marketName" -> {
                        val key = call.argument<String>("key")
                        if (key == null || !key.startsWith("ro.product.")) {
                            result.error("bad_key", "unsupported property", null)
                        } else {
                            result.success(readSystemProperty(key))
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "anchor_app/installed_apps")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isInstalled" -> {
                        val packages = call.argument<List<*>>("packages")
                            ?.mapNotNull { it as? String }
                            .orEmpty()
                        if (packages.isEmpty()) {
                            result.error("bad_arguments", "缺少包名", null)
                        } else {
                            result.success(packages.any(::isPackageInstalled))
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        val reminders = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "anchor_app/reminder_launch"
        )
        launchChannel = reminders
        reminders.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumePendingLaunch" -> {
                    val pending = pendingLaunch
                    pendingLaunch = null
                    result.success(pending)
                }
                "scheduleLaunchAlarm" -> {
                    val id = call.argument<Int>("id")
                    val whenMillis = call.argument<Number>("when")?.toLong()
                    val payload = call.argument<String>("payload")
                    if (id != null && whenMillis != null && !payload.isNullOrEmpty()) {
                        ReminderLaunchScheduler.scheduleAt(this, id, whenMillis, payload)
                    }
                    result.success(true)
                }
                "scheduleLaunchAlarms" -> {
                    ReminderLaunchScheduler.scheduleAll(this, alarmsFrom(call.arguments))
                    result.success(true)
                }
                "cancelAllLaunchAlarms" -> {
                    ReminderLaunchScheduler.cancelAll(this)
                    result.success(true)
                }
                "cancelLaunchAlarm" -> {
                    call.argument<Int>("id")?.let {
                        ReminderLaunchScheduler.cancelOne(this, it)
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun readLaunchIntent(intent: Intent?): Map<String, Any?>? {
        if (intent == null) return null
        val payload = intent.getStringExtra(ReminderLaunchScheduler.EXTRA_PAYLOAD)
        if (payload.isNullOrEmpty()) return null
        val id = intent.getIntExtra(ReminderLaunchScheduler.EXTRA_ID, 0)
        // 消费掉再移除，避免 Activity 重建时同一条提醒又弹一次。
        intent.removeExtra(ReminderLaunchScheduler.EXTRA_PAYLOAD)
        intent.removeExtra(ReminderLaunchScheduler.EXTRA_ID)
        return mapOf("payload" to payload, "id" to id)
    }

    private fun alarmsFrom(arguments: Any?): List<Map<String, Any?>> {
        val raw = (arguments as? Map<*, *>)?.get("alarms") as? List<*> ?: return emptyList()
        return raw.mapNotNull { item ->
            val map = item as? Map<*, *> ?: return@mapNotNull null
            map.entries
                .mapNotNull { entry ->
                    (entry.key as? String)?.let { key -> key to entry.value }
                }
                .toMap()
        }
    }

    /// `ro.product.marketname` 是 OEM 写进系统属性的市场名（如「Xiaomi 15 Ultra」），
    /// 不在公开 SDK 里，只能反射读取；失败就返回 null 让 Dart 侧退回机型代码。
    private fun readSystemProperty(key: String): String? {
        return try {
            val systemProperties = Class.forName("android.os.SystemProperties")
            val get = systemProperties.getMethod("get", String::class.java)
            (get.invoke(null, key) as? String)?.trim()?.takeIf { it.isNotEmpty() }
        } catch (_: Throwable) {
            null
        }
    }

    private fun isPackageInstalled(packageName: String): Boolean {
        return try {
            packageManager.getPackageInfo(packageName, 0)
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }
    }

    // ── 后台自启动 / 电池优化引导 ─────────────────────────────────────────────
    //
    // 厂商 ROM 不允许 App 直接开关「自启动」，只能把用户带到对应的系统页面。
    // 这里只负责跳转，且全部由用户在 App 内点按触发；没有读取或修改权限状态。

    private fun backgroundStatus(): Map<String, Any?> {
        return mapOf(
            "manufacturer" to Build.MANUFACTURER,
            "brand" to Build.BRAND,
            "batteryOptimized" to isBatteryOptimized(),
            "backgroundRestricted" to isBackgroundRestricted(),
            "autostartKnown" to oemAutostartIntents().isNotEmpty(),
            "autostartAllowed" to isMiuiOpAllowed(MIUI_AUTO_START_OP),
            "lockScreenAllowed" to isMiuiOpAllowed(MIUI_SHOW_ON_LOCK_OP),
            "backgroundPopupAllowed" to isMiuiOpAllowed(MIUI_BACKGROUND_POPUP_OP),
            "overlayAllowed" to canDrawOverlays(),
            "sdkInt" to Build.VERSION.SDK_INT,
        )
    }

    /// 「显示在其他应用上层」是 Android 允许后台启动 Activity 的公开豁免；
    /// 没有它，桌面 / 其他 App 上的提醒只能退化成通知。
    private fun canDrawOverlays(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        return Settings.canDrawOverlays(this)
    }

    private fun openOverlaySettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val direct = Intent(
            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
            Uri.parse("package:$packageName")
        )
        return startFirstActivity(listOf(direct, appDetailsIntent()))
    }

    /// MIUI / HyperOS 把「自启动 / 锁屏显示 / 后台弹出界面」存在自定义
    /// AppOps 里（AOSP 没有这些 op 编号）；其他 ROM 读不到，返回 null 让
    /// Dart 侧只展示跳转说明。
    private fun isMiuiOpAllowed(op: Int): Boolean? {
        val key = "${Build.MANUFACTURER} ${Build.BRAND}".lowercase(Locale.ROOT)
        val isMiui =
            key.contains("xiaomi") || key.contains("redmi") || key.contains("poco")
        if (!isMiui) return null
        return try {
            val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            val method = AppOpsManager::class.java.getMethod(
                "checkOpNoThrow",
                Int::class.javaPrimitiveType,
                Int::class.javaPrimitiveType,
                String::class.java
            )
            val mode = method.invoke(
                appOps,
                op,
                Process.myUid(),
                packageName
            ) as Int
            mode == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            null
        }
    }

    private fun isBatteryOptimized(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val power = getSystemService(Context.POWER_SERVICE) as PowerManager
        return !power.isIgnoringBatteryOptimizations(packageName)
    }

    /// AOSP 的「限制后台运行」开关（Android 9+ 公开 API）。OPPO / vivo 等
    /// 没有公开自启动状态的 ROM 也能用它读到至少一项真实后台限制。
    private fun isBackgroundRestricted(): Boolean? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return null
        return try {
            val manager = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
            manager.isBackgroundRestricted
        } catch (_: Exception) {
            null
        }
    }

    private fun openAutostartSettings(): Boolean {
        val intents = oemAutostartIntents().toMutableList()
        intents.add(appDetailsIntent())
        return startFirstActivity(intents)
    }

    private fun openBatterySettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
        val power = getSystemService(Context.POWER_SERVICE) as PowerManager
        if (power.isIgnoringBatteryOptimizations(packageName)) return true
        val direct = Intent(
            Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
            Uri.parse("package:$packageName")
        )
        if (startFirstActivity(listOf(direct))) return true
        return startFirstActivity(
            listOf(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        )
    }

    private fun appDetailsIntent(): Intent = Intent(
        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
        Uri.parse("package:$packageName")
    )

    /// 「允许后台运行 / 耗电管理」：OPPO / vivo / 华为把省电策略放在自家
    /// 手机管家里，AOSP 的电池优化列表读不到；读不到状态时至少带用户到正确页面。
    private fun openBackgroundSettings(): Boolean {
        val intents = oemBackgroundIntents().toMutableList()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            intents.add(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        }
        intents.add(appDetailsIntent())
        return startFirstActivity(intents)
    }

    /// 「后台弹出界面」：OPPO / vivo 在权限管理里，没有公开读取 API，
    /// 只能按厂商页面引导，并让 Dart 侧用「用户是否处理过」兜底。
    private fun openBackgroundPopupSettings(): Boolean {
        val intents = oemBackgroundPopupIntents().toMutableList()
        intents.add(appDetailsIntent())
        return startFirstActivity(intents)
    }

    private fun oemBackgroundIntents(): List<Intent> {
        val key = "${Build.MANUFACTURER} ${Build.BRAND}".lowercase(Locale.ROOT)
        val oppo = key.contains("oppo") || key.contains("realme") ||
            key.contains("oneplus")
        val vivo = key.contains("vivo") || key.contains("iqoo")
        val huawei = key.contains("huawei") || key.contains("honor")
        return when {
            oppo -> listOf(
                componentIntent(
                    "com.coloros.oppoguardelf",
                    "com.coloros.powermanager.fuelgaue.PowerUsageModelActivity"
                ).apply { putExtra("packageName", packageName) },
                componentIntent(
                    "com.coloros.safecenter",
                    "com.coloros.safecenter.permission.PermissionManagerActivity"
                )
            )
            vivo -> listOf(
                componentIntent(
                    "com.iqoo.secure",
                    "com.iqoo.secure.ui.phoneoptimize.BgStartUpManager"
                ),
                componentIntent(
                    "com.vivo.permissionmanager",
                    "com.vivo.permissionmanager.activity.PurviewTabActivity"
                )
            )
            huawei -> listOf(
                componentIntent(
                    "com.huawei.systemmanager",
                    "com.huawei.systemmanager.power.ui.HwPowerManagerActivity"
                ),
                componentIntent(
                    "com.hihonor.systemmanager",
                    "com.hihonor.systemmanager.power.ui.HwPowerManagerActivity"
                )
            )
            else -> emptyList()
        }
    }

    private fun oemBackgroundPopupIntents(): List<Intent> {
        val key = "${Build.MANUFACTURER} ${Build.BRAND}".lowercase(Locale.ROOT)
        val oppo = key.contains("oppo") || key.contains("realme") ||
            key.contains("oneplus")
        val vivo = key.contains("vivo") || key.contains("iqoo")
        val huawei = key.contains("huawei") || key.contains("honor")
        return when {
            oppo -> listOf(
                componentIntent(
                    "com.coloros.safecenter",
                    "com.coloros.safecenter.permission.PermissionManagerActivity"
                ),
                componentIntent(
                    "com.oppo.safe",
                    "com.oppo.safe.permission.PermissionSettingsActivity"
                )
            )
            vivo -> listOf(
                componentIntent(
                    "com.vivo.permissionmanager",
                    "com.vivo.permissionmanager.activity.PurviewTabActivity"
                ),
                componentIntent(
                    "com.iqoo.secure",
                    "com.iqoo.secure.ui.phoneoptimize.BgStartUpManager"
                )
            )
            huawei -> listOf(
                componentIntent(
                    "com.huawei.systemmanager",
                    "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"
                ),
                componentIntent(
                    "com.hihonor.systemmanager",
                    "com.hihonor.systemmanager.startupmgr.ui.StartupNormalAppListActivity"
                )
            )
            else -> emptyList()
        }
    }

    private fun componentIntent(pkg: String, cls: String): Intent =
        Intent().setComponent(ComponentName(pkg, cls))

    // ── 全屏提醒 ─────────────────────────────────────────────────────────────
    //
    // Android 14 起 USE_FULL_SCREEN_INTENT 默认不再直接授予，需要在系统设置里
    // 由用户单独允许；更早的版本默认允许。

    private fun canUseFullScreenIntent(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return true
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return manager.canUseFullScreenIntent()
    }

    private fun openFullScreenIntentSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return false
        val direct = Intent(
            Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
            Uri.parse("package:$packageName")
        )
        return startFirstActivity(listOf(direct, appDetailsIntent()))
    }

    // ── 准时提醒 ─────────────────────────────────────────────────────────────
    //
    // Android 12 起精确闹钟（SCHEDULE_EXACT_ALARM）默认关闭，未允许时系统会
    // 把提醒推迟到一小时窗口内；全屏提醒要准点弹出，必须引导用户打开。

    private fun canScheduleExactAlarms(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val manager = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return manager.canScheduleExactAlarms()
    }

    private fun openExactAlarmSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return false
        val direct = Intent(
            Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
            Uri.parse("package:$packageName")
        )
        return startFirstActivity(listOf(direct, appDetailsIntent()))
    }

    // ── 全屏提醒铃声 ─────────────────────────────────────────────────────────
    //
    // 全屏提醒亮屏后由提醒页主动循环播放内置铃声，走 STREAM_ALARM。
    // 通知通道的声音在部分 ROM 的锁屏 / 全屏场景会被静音，页面内播放
    // 才能保证用户一定听得到，效果接近来电铃声。

    private var alarmPlayer: MediaPlayer? = null

    private fun startAlarmSound(resource: String?) {
        stopAlarmSound()
        if (resource.isNullOrEmpty()) return
        val resId = resources.getIdentifier(resource, "raw", packageName)
        if (resId == 0) return
        val player = MediaPlayer()
        try {
            player.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            player.setDataSource(this, Uri.parse("android.resource://$packageName/$resId"))
            player.isLooping = true
            player.prepare()
            player.start()
            alarmPlayer = player
        } catch (_: Exception) {
            player.release()
        }
    }

    private fun stopAlarmSound() {
        val player = alarmPlayer ?: return
        alarmPlayer = null
        try {
            if (player.isPlaying) player.stop()
        } catch (_: Exception) {
            // 播放器已释放或未进入播放态，忽略。
        }
        player.release()
    }

    override fun onDestroy() {
        xiaomiAccountBridge?.dispose()
        xiaomiAccountBridge = null
        stopAlarmSound()
        super.onDestroy()
    }

    /// 按厂商返回自启动管理页；未识别的 ROM 返回空列表，由调用方退到应用详情。
    private fun oemAutostartIntents(): List<Intent> {
        val manufacturer = Build.MANUFACTURER.lowercase(Locale.ROOT)
        val brand = Build.BRAND.lowercase(Locale.ROOT)
        val key = "$manufacturer $brand"

        return when {
            key.contains("xiaomi") || key.contains("redmi") || key.contains("poco") ->
                listOf(
                    componentIntent(
                        "com.miui.securitycenter",
                        "com.miui.permcenter.autostart.AutoStartManagementActivity"
                    )
                )
            key.contains("huawei") || key.contains("honor") ->
                listOf(
                    componentIntent(
                        "com.huawei.systemmanager",
                        "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"
                    ),
                    componentIntent(
                        "com.huawei.systemmanager",
                        "com.huawei.systemmanager.optimize.process.ProtectActivity"
                    ),
                    componentIntent(
                        "com.hihonor.systemmanager",
                        "com.hihonor.systemmanager.startupmgr.ui.StartupNormalAppListActivity"
                    ),
                    componentIntent(
                        "com.hihonor.systemmanager",
                        "com.hihonor.systemmanager.optimize.process.ProtectActivity"
                    )
                )
            key.contains("oppo") || key.contains("realme") || key.contains("oneplus") ->
                listOf(
                    componentIntent(
                        "com.coloros.safecenter",
                        "com.coloros.safecenter.permission.startup.StartupAppListActivity"
                    ),
                    componentIntent(
                        "com.coloros.safecenter",
                        "com.coloros.safecenter.startupapp.StartupAppListActivity"
                    ),
                    componentIntent(
                        "com.oppo.safe",
                        "com.oppo.safe.permission.startup.StartupAppListActivity"
                    ),
                    componentIntent(
                        "com.oppo.safe",
                        "com.oppo.safe.startupapp.StartupAppListActivity"
                    ),
                    componentIntent(
                        "com.oneplus.security",
                        "com.oneplus.security.chainlaunch.view.ChainLaunchAppListActivity"
                    )
                )
            key.contains("vivo") || key.contains("iqoo") ->
                listOf(
                    componentIntent(
                        "com.vivo.permissionmanager",
                        "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"
                    ),
                    componentIntent(
                        "com.iqoo.secure",
                        "com.iqoo.secure.ui.phoneoptimize.BgStartUpManager"
                    ),
                    componentIntent(
                        "com.iqoo.secure",
                        "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity"
                    )
                )
            key.contains("meizu") ->
                listOf(
                    componentIntent(
                        "com.meizu.safe",
                        "com.meizu.safe.permission.PermissionMainActivity"
                    )
                )
            key.contains("samsung") ->
                listOf(
                    componentIntent(
                        "com.samsung.android.lool",
                        "com.samsung.android.sm.ui.battery.BatteryActivity"
                    )
                )
            key.contains("asus") ->
                listOf(
                    componentIntent(
                        "com.asus.mobilemanager",
                        "com.asus.mobilemanager.autostart.AutoStartActivity"
                    )
                )
            key.contains("letv") || key.contains("leeco") ->
                listOf(
                    componentIntent(
                        "com.letv.android.letvsafe",
                        "com.letv.android.letvsafe.AutobootManageActivity"
                    )
                )
            else -> emptyList()
        }
    }

    /// 逐个尝试；系统里不存在的厂商页面会抛 ActivityNotFoundException，继续下一个。
    private fun startFirstActivity(intents: List<Intent>): Boolean {
        for (intent in intents) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
                return true
            } catch (_: Exception) {
                // 该 ROM 没有这个页面，尝试下一个候选。
            }
        }
        return false
    }

    private fun openFilePicker(result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.error("busy", "A file picker is already open", null)
            return
        }
        pendingResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
        }
        startActivityForResult(intent, PICK_FILE_REQUEST)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != PICK_FILE_REQUEST) return
        val result = pendingResult ?: return
        pendingResult = null

        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return
        }

        var name: String? = null
        var size: Long? = null
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            val sizeIndex = cursor.getColumnIndex(OpenableColumns.SIZE)
            if (cursor.moveToFirst()) {
                if (nameIndex >= 0) name = cursor.getString(nameIndex)
                if (sizeIndex >= 0 && !cursor.isNull(sizeIndex)) {
                    size = cursor.getLong(sizeIndex)
                }
            }
        }
        if (name.isNullOrEmpty()) name = uri.lastPathSegment ?: "file"
        if (size != null && size!! > MAX_FILE_BYTES) {
            result.error("too_large", "附件不能超过 20 MB", null)
            return
        }

        val bytes = try {
            contentResolver.openInputStream(uri)?.use { it.readBytes() }
        } catch (error: Exception) {
            result.error("read_failed", "无法读取所选文件", null)
            return
        }
        if (bytes == null) {
            result.error("read_failed", "无法读取所选文件", null)
            return
        }

        result.success(
            mapOf(
                "name" to name,
                "size" to bytes.size.toLong(),
                "mime" to (contentResolver.getType(uri) ?: "application/octet-stream"),
                "bytes" to bytes,
            )
        )
    }

    companion object {
        private const val PICK_FILE_REQUEST = 0xA11
        private const val MAX_FILE_BYTES = 20L * 1024 * 1024

        /// MIUI / HyperOS 的自定义 AppOps（AOSP 没有这些 op 编号）。
        private const val MIUI_AUTO_START_OP = 10008
        private const val MIUI_SHOW_ON_LOCK_OP = 10020
        private const val MIUI_BACKGROUND_POPUP_OP = 10021
    }
}
