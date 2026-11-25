package com.postliu.douyin_login

import android.content.Context
import android.content.Intent
import com.bytedance.sdk.open.aweme.CommonConstants
import com.bytedance.sdk.open.aweme.authorize.model.Authorization
import com.bytedance.sdk.open.aweme.common.handler.IApiEventHandler
import com.bytedance.sdk.open.aweme.common.model.BaseReq
import com.bytedance.sdk.open.aweme.common.model.BaseResp
import com.bytedance.sdk.open.douyin.DouYinOpenApiFactory
import com.bytedance.sdk.open.douyin.DouYinOpenConfig
import com.bytedance.sdk.open.douyin.api.DouYinOpenApi
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.PluginRegistry

class DouyinPlugin : FlutterPlugin, MethodCallHandler, ActivityAware,
    PluginRegistry.NewIntentListener {

    companion object {
        const val Init = "init"
        const val AuthorizedLogin = "AuthorizedLogin"
        const val OnAuthorCallback = "onAuthorCallback"
    }

    private lateinit var channel: MethodChannel
    private lateinit var context: Context
    private var activityBinding: ActivityPluginBinding? = null
    private var douYinOpenApi: DouYinOpenApi? = null
    private var pendingState: String? = null

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        binding.addOnNewIntentListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activityBinding?.removeOnNewIntentListener(this)
        activityBinding = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        onAttachedToActivity(binding)
    }

    override fun onDetachedFromActivity() {
        onDetachedFromActivityForConfigChanges()
    }

    override fun onNewIntent(intent: Intent): Boolean {
        val extra = DouyinCallbackActivity.extraCallback(intent) ?: return false
        val api = douYinOpenApi ?: return false
        api.handleIntent(extra, iApiEventHandler)
        return true
    }

    private fun sendAuthorizationResponse(
        code: Int,
        state: String?,
        authCode: String? = null,
        permissions: String? = null,
    ) {
        channel.invokeMethod(
            OnAuthorCallback,
            mapOf(
                "code" to code,
                "permission" to permissions,
                "authCode" to authCode,
                "state" to state,
            ),
        )
    }

    private val iApiEventHandler = object : IApiEventHandler {
        override fun onReq(baseReq: BaseReq) = Unit

        override fun onResp(baseResp: BaseResp) {
            if (baseResp.type != CommonConstants.ModeType.SEND_AUTH_RESPONSE ||
                baseResp !is Authorization.Response
            ) {
                return
            }
            val expectedState = pendingState ?: return
            val responseState = baseResp.state
            if (responseState != null && responseState != expectedState) {
                return
            }
            pendingState = null
            if (baseResp.errorCode == 0 && responseState != expectedState) {
                sendAuthorizationResponse(-1, expectedState)
                return
            }
            sendAuthorizationResponse(
                code = baseResp.errorCode,
                state = responseState ?: expectedState,
                authCode = baseResp.authCode,
                permissions = baseResp.grantedPermissions.orEmpty(),
            )
        }

        override fun onErrorIntent(intent: Intent) {
            val state = pendingState ?: return
            pendingState = null
            sendAuthorizationResponse(-1, state)
        }
    }

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "douyin")
        channel.setMethodCallHandler(this)
        context = flutterPluginBinding.applicationContext
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            Init -> handleInitCall(call, result)
            AuthorizedLogin -> handleAuthorCall(call, result)
            else -> result.notImplemented()
        }
    }

    private fun handleInitCall(call: MethodCall, result: Result) {
        val clientKey = call.argument<String>("apiKey")
        if (clientKey.isNullOrBlank()) {
            result.error("invalid_client_key", "抖音 Client Key 不能为空", null)
            return
        }
        try {
            if (!DouYinOpenApiFactory.init(DouYinOpenConfig(clientKey))) {
                result.error("init_failed", "抖音 SDK 初始化失败", null)
                return
            }
            douYinOpenApi = null
            result.success("success")
        } catch (error: Exception) {
            result.error("init_failed", "抖音 SDK 初始化失败", null)
        }
    }

    private fun handleAuthorCall(call: MethodCall, result: Result) {
        if (pendingState != null) {
            result.error("authorization_in_progress", "已有抖音授权请求正在进行", null)
            return
        }
        val state = call.argument<String>("state")
        if (state.isNullOrBlank()) {
            result.error("invalid_state", "抖音授权 state 不能为空", null)
            return
        }
        val activity = activityBinding?.activity
        if (activity == null) {
            result.error("activity_unavailable", "当前页面不可用", null)
            return
        }
        try {
            if (douYinOpenApi == null) {
                douYinOpenApi = DouYinOpenApiFactory.create(activity)
            }
            val request = Authorization.Request().apply {
                scope = call.argument<String>("scope")
                this.state = state
                callerLocalEntry = "${context.packageName}.douyinapi.DouYinEntryActivity"
            }
            pendingState = state
            if (douYinOpenApi?.authorize(request) != true) {
                pendingState = null
                result.error("authorization_failed", "无法启动抖音授权", null)
            } else {
                result.success("success")
            }
        } catch (error: Exception) {
            pendingState = null
            result.error("authorization_failed", "无法启动抖音授权", null)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        pendingState = null
    }
}
