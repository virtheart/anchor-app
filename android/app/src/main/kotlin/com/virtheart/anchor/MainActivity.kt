package com.virtheart.anchor

import android.app.Activity
import android.content.Intent
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "anchor_app/files")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickFile" -> openFilePicker(result)
                    else -> result.notImplemented()
                }
            }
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
    }
}
