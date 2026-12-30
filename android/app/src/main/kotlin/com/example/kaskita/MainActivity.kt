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
        private const val HOME_WIDGET_CHANNEL = "id.kaskita.app/home_widget"
        private const val OTA_INSTALLER_CHANNEL = "id.kaskita.app/ota_installer"
    }

    private var shareMethodChannel: MethodChannel? = null
    private var homeWidgetChannel: MethodChannel? = null
    private var pendingSharedImagePath: String? = null
    private var pendingQuickAction: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleIncomingIntents(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIncomingIntents(intent)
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

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            OTA_INSTALLER_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "canRequestPackageInstalls" -> {
                    result.success(OtaInstallerHelper.canRequestPackageInstalls(this))
                }
                "openUnknownAppSourcesSettings" -> {
                    result.success(OtaInstallerHelper.openUnknownAppSourcesSettings(this))
                }
                "installApk" -> {
                    val filePath = call.argument<String>("filePath")
                    if (filePath.isNullOrBlank()) {
                        result.success(OtaInstallerHelper.RESULT_FAILED)
                    } else {
                        result.success(OtaInstallerHelper.installApk(this, filePath))
                    }
                }
                else -> result.notImplemented()
            }
        }

        homeWidgetChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HOME_WIDGET_CHANNEL
        ).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateWidgetSummary" -> {
                        val title = call.argument<String>("title") ?: "KASKITA • SALDO DOMPET"
                        val balance = call.argument<String>("balance") ?: "Rp 0"
                        val safeText = call.argument<String>("safeText") ?: "Dana Aman: Rp 0"
                        val quickAddLabel = call.argument<String>("quickAddLabel") ?: "+ Catat"
                        val prefs = getSharedPreferences(
                            KasKitaWidgetProvider.PREFS_NAME,
                            MODE_PRIVATE
                        )
                        prefs.edit()
                            .putString(KasKitaWidgetProvider.KEY_TITLE, title)
                            .putString(KasKitaWidgetProvider.KEY_BALANCE, balance)
                            .putString(KasKitaWidgetProvider.KEY_SAFE_TEXT, safeText)
                            .putString(KasKitaWidgetProvider.KEY_QUICK_ADD_LABEL, quickAddLabel)
                            .apply()
                        KasKitaWidgetProvider.refreshAllWidgets(applicationContext)
                        result.success(true)
                    }
                    "consumePendingQuickAction" -> {
                        val action = pendingQuickAction
                        pendingQuickAction = null
                        result.success(action)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    private fun handleIncomingIntents(intent: Intent?) {
        if (intent == null) return
        val quickAction = intent.getStringExtra(KasKitaWidgetProvider.EXTRA_QUICK_ACTION)
        if (!quickAction.isNullOrBlank()) {
            intent.removeExtra(KasKitaWidgetProvider.EXTRA_QUICK_ACTION)
            val channel = homeWidgetChannel
            if (channel != null) {
                runOnUiThread {
                    channel.invokeMethod("onQuickAction", quickAction)
                }
            } else {
                pendingQuickAction = quickAction
            }
            return
        }
        handleShareIntent(intent)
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
