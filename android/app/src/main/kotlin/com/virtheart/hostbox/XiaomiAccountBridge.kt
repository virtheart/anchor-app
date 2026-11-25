package com.virtheart.hostbox

import android.app.Activity
import android.content.pm.PackageManager
import android.os.Build
import com.xiaomi.ecosys.account.MiAccount
import com.xiaomi.ecosys.account.callback.LoginCallback
import com.xiaomi.ecosys.account.param.OAuthQuickLoginParam
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

internal class XiaomiAccountBridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private val channel = MethodChannel(messenger, CHANNEL)
    private var pendingRequest: LoginRequest? = null

    init {
        channel.setMethodCallHandler(::handleCall)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        val request = pendingRequest ?: return
        finish(
            request,
            error = "cancelled",
            message = "小米登录已取消",
        )
    }

    private fun handleCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "login") {
            result.notImplemented()
            return
        }
        if (pendingRequest != null) {
            result.error("in_progress", "小米登录正在进行中", null)
            return
        }

        val state = call.argument<String>("state")
        val nonce = call.argument<String>("nonce")
        if (state == null || nonce == null || !TOKEN.matches(state) || !TOKEN.matches(nonce)) {
            result.error("invalid_arguments", "state 或 nonce 无效", null)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            result.error("unsupported", "小米一键登录需要 Android 11 或更高版本", null)
            return
        }

        val clientId = runCatching {
            activity.packageManager.getApplicationInfo(
                activity.packageName,
                PackageManager.GET_META_DATA,
            ).metaData?.getString(APP_ID)?.trim()
        }.getOrNull()
        if (clientId.isNullOrEmpty()) {
            result.error("config_error", "小米账号 AppID 未配置", null)
            return
        }

        val request = LoginRequest(result, state, nonce)
        pendingRequest = request
        val supported = try {
            MiAccount.getInstance().checkLoginSupport(activity, 0, 1)
        } catch (error: Exception) {
            finishSdkError(request, error)
            return
        }
        if (!supported) {
            finish(
                request,
                error = "unsupported",
                message = "当前设备或小米账号版本不支持一键登录",
            )
            return
        }

        val params = OAuthQuickLoginParam.Builder()
            .clientId(clientId)
            .loginType(1)
            .state(state)
            .nonce(nonce)
            .privacyUrl(PRIVACY_URL)
            .privacyText("HostBox 隐私政策")
            .userAgreementUrl(TERMS_URL)
            .userAgreementText("HostBox 用户协议")
            .showOtherLoginBtn(false)
            .bizType(0)
            .build()
        val callback = object : LoginCallback {
            override fun onSuccess(authCode: String?, returnedState: String?, returnedNonce: String?) {
                if (authCode.isNullOrEmpty()) {
                    finish(
                        request,
                        error = "sdk_error",
                        message = "小米账号未返回授权码",
                    )
                    return
                }
                if (returnedState == null ||
                    returnedNonce == null ||
                    !secureEquals(returnedState, state) ||
                    !secureEquals(returnedNonce, nonce)
                ) {
                    finish(
                        request,
                        error = "state_mismatch",
                        message = "小米登录回调校验失败，请重试",
                    )
                    return
                }
                finish(request) {
                    it.success(
                        mapOf(
                            "auth_code" to authCode,
                            "state" to returnedState,
                            "nonce" to returnedNonce,
                        )
                    )
                }
            }

            override fun onCancel() {
                finish(request, error = "cancelled", message = "已取消小米登录")
            }

            override fun onLoginOther() {
                finish(request, error = "cancelled", message = "已选择其他登录方式")
            }

            override fun onFail(
                errorCode: Int,
                subErrorCode: Int,
                errorMsg: String?,
                subErrMessage: String?,
            ) {
                val code = when (errorCode) {
                    -1001 -> "cancelled"
                    -1002 -> "unsupported"
                    else -> "sdk_error"
                }
                finish(
                    request,
                    error = code,
                    message = errorMsg?.takeIf { it.isNotBlank() } ?: "小米登录失败",
                    sdkCode = errorCode,
                    subErrorCode = subErrorCode,
                    sdkMessage = subErrMessage,
                )
            }
        }
        try {
            MiAccount.getInstance().login(activity, params, callback)
        } catch (error: Exception) {
            finishSdkError(request, error)
        }
    }

    private fun finishSdkError(request: LoginRequest, error: Exception) {
        finish(
            request,
            error = "sdk_error",
            message = error.message ?: "小米登录 SDK 调用失败",
        )
    }

    private fun finish(
        request: LoginRequest,
        error: String? = null,
        message: String? = null,
        sdkCode: Int? = null,
        subErrorCode: Int? = null,
        sdkMessage: String? = null,
        success: ((MethodChannel.Result) -> Unit)? = null,
    ) {
        activity.runOnUiThread {
            if (pendingRequest !== request) return@runOnUiThread
            pendingRequest = null
            if (success != null) {
                success(request.result)
            } else {
                request.result.error(
                    error ?: "sdk_error",
                    message,
                    buildMap {
                        sdkCode?.let { put("sdk_code", it) }
                        subErrorCode?.let { put("sub_error_code", it) }
                        sdkMessage?.let { put("sdk_message", it) }
                    },
                )
            }
        }
    }

    private fun secureEquals(left: String, right: String): Boolean =
        MessageDigest.isEqual(
            left.toByteArray(Charsets.UTF_8),
            right.toByteArray(Charsets.UTF_8),
        )

    private data class LoginRequest(
        val result: MethodChannel.Result,
        val state: String,
        val nonce: String,
    )

    private companion object {
        const val CHANNEL = "anchor_app/xiaomi_account"
        const val APP_ID = "com.xiaomi.xms.APP_ID"
        const val PRIVACY_URL = "https://hostbox.virtheart.com/privacy/embed"
        const val TERMS_URL = "https://hostbox.virtheart.com/terms/embed"
        val TOKEN = Regex("^[0-9a-zA-Z:/\\.\\-_]{1,255}$")
    }
}
