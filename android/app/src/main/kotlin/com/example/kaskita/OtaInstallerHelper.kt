package com.example.kaskita

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import java.io.File

/**
 * Helper native Android untuk mengecek izin pemasangan APK tidak dikenal,
 * membuka layar pengaturan izin terkait, dan meluncurkan Package Installer
 * untuk berkas APK yang diunduh di dalam cache internal aplikasi.
 */
object OtaInstallerHelper {
    private const val OTA_CACHE_DIR = "ota_updates"
    private const val APK_MIME_TYPE = "application/vnd.android.package-archive"

    const val RESULT_LAUNCHED = "LAUNCHED"
    const val RESULT_PERMISSION_REQUIRED = "PERMISSION_REQUIRED"
    const val RESULT_FAILED = "FAILED"

    fun canRequestPackageInstalls(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    fun openUnknownAppSourcesSettings(activity: Activity): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return true
        }
        return try {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${activity.packageName}")
            ).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun installApk(activity: Activity, filePath: String): String {
        val apkFile = File(filePath)
        if (!apkFile.exists() || !apkFile.isFile || apkFile.length() <= 0L) {
            return RESULT_FAILED
        }

        // Validasi keamanan: hanya izinkan pemasangan APK dari direktori cache ota_updates milik aplikasi.
        val allowedRoot = File(activity.cacheDir, OTA_CACHE_DIR)
        val canonicalRoot = try {
            allowedRoot.canonicalPath
        } catch (_: Exception) {
            return RESULT_FAILED
        }
        val canonicalApk = try {
            apkFile.canonicalPath
        } catch (_: Exception) {
            return RESULT_FAILED
        }
        if (!canonicalApk.startsWith("$canonicalRoot${File.separator}")) {
            return RESULT_FAILED
        }

        if (!canRequestPackageInstalls(activity)) {
            return RESULT_PERMISSION_REQUIRED
        }

        return try {
            val authority = "${activity.packageName}.ota_fileprovider"
            val contentUri = FileProvider.getUriForFile(activity, authority, apkFile)
            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(contentUri, APK_MIME_TYPE)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            activity.startActivity(installIntent)
            RESULT_LAUNCHED
        } catch (_: Exception) {
            RESULT_FAILED
        }
    }
}
