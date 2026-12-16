package com.example.kaskita

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import android.webkit.MimeTypeMap
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val PRIVACY_CHANNEL = "id.kaskita.app/privacy"
        private const val SHARE_CHANNEL = "id.kaskita.app/share_intent"
        private const val DEVICE_INFO_CHANNEL = "id.kaskita.app/device_info"
    }

    private var shareMethodChannel: MethodChannel? = null
    private var pendingSharedImagePath: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleShareIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleShareIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PRIVACY_CHANNEL
        ).setMethodCallHandler { call, result ->
            if (call.method == "setSecureFlag") {
                val enabled = call.argument<Boolean>("enabled") ?: false
                runOnUiThread {
                    if (enabled) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                }
                result.success(null)
            } else {
                result.notImplemented()
            }
        }

        shareMethodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SHARE_CHANNEL
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                if (call.method == "consumePendingSharedImage") {
                    val path = pendingSharedImagePath
                    pendingSharedImagePath = null
                    result.success(path)
                } else {
                    result.notImplemented()
                }
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DEVICE_INFO_CHANNEL
        ).setMethodCallHandler { call, result ->
            if (call.method == "getSupportedAbis") {
                result.success(Build.SUPPORTED_ABIS.toList())
            } else {
                result.notImplemented()
            }
        }
    }

    private fun handleShareIntent(intent: Intent?) {
        if (intent == null) return
        if (intent.action != Intent.ACTION_SEND) return
        val mimeType = intent.type ?: return
        if (!mimeType.startsWith("image/")) return

        val uri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }
        if (uri == null) return

        // Cegah pemrosesan ulang intent yang sama saat rotasi layar / recreation.
        intent.action = ""
        intent.removeExtra(Intent.EXTRA_STREAM)

        val copiedPath = copySharedImageToCache(uri) ?: return
        val channel = shareMethodChannel
        if (channel != null) {
            runOnUiThread {
                channel.invokeMethod("onSharedImage", copiedPath)
            }
        } else {
            pendingSharedImagePath = copiedPath
        }
    }

    private fun copySharedImageToCache(uri: Uri): String? {
        return try {
            val mime = contentResolver.getType(uri)
            val ext = MimeTypeMap.getSingleton()
                .getExtensionFromMimeType(mime)
                ?.takeIf { it.isNotBlank() }
                ?: "jpg"
            val targetFile = File(
                cacheDir,
                "shared_receipt_${System.currentTimeMillis()}.$ext"
            )
            contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(targetFile).use { output ->
                    input.copyTo(output)
                }
            } ?: return null
            if (targetFile.exists() && targetFile.length() > 0L) {
                targetFile.absolutePath
            } else {
                targetFile.delete()
                null
            }
        } catch (_: Exception) {
            null
        }
    }
}
