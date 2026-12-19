package com.maheshmudem.smartkhata

import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    companion object {
        private const val SHARE_CHANNEL = "com.maheshmudem.smartkhata/share"
        private const val WA_CONSUMER = "com.whatsapp"
        private const val WA_BUSINESS = "com.whatsapp.w4b"
        private const val REQ_PICK_BACKUP = 4109
        private const val MAX_RESTORE_BYTES = 64L * 1024L * 1024L
    }

    private val ioExecutor = Executors.newSingleThreadExecutor()
    private var pendingPickResult: MethodChannel.Result? = null

    override fun onDestroy() {
        ioExecutor.shutdownNow()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            SHARE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "shareImage" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName") ?: "smart_khata_bill.png"
                    val text = call.argument<String>("text") ?: ""
                    val phone = call.argument<String>("phone")
                    val preferWhatsApp = call.argument<Boolean>("preferWhatsApp") ?: false
                    if (bytes == null || bytes.isEmpty()) {
                        result.success("unavailable")
                        return@setMethodCallHandler
                    }
                    shareFileAsync(
                        bytes = bytes,
                        fileName = fileName,
                        mimeType = "image/png",
                        defaultExtension = ".png",
                        text = text,
                        phone = phone,
                        preferWhatsApp = preferWhatsApp,
                        result = result,
                    )
                }

                "shareFile" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName") ?: "smart_khata_export.csv"
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    val text = call.argument<String>("text") ?: ""
                    val phone = call.argument<String>("phone")
                    val preferWhatsApp = call.argument<Boolean>("preferWhatsApp") ?: false
                    if (bytes == null || bytes.isEmpty()) {
                        result.success("unavailable")
                        return@setMethodCallHandler
                    }
                    shareFileAsync(
                        bytes = bytes,
                        fileName = fileName,
                        mimeType = mimeType,
                        defaultExtension = "",
                        text = text,
                        phone = phone,
                        preferWhatsApp = preferWhatsApp,
                        result = result,
                    )
                }

                "shareText" -> {
                    val text = call.argument<String>("text") ?: ""
                    val phone = call.argument<String>("phone")
                    val preferWhatsApp = call.argument<Boolean>("preferWhatsApp") ?: false
                    if (text.isBlank()) {
                        result.success("unavailable")
                        return@setMethodCallHandler
                    }
                    result.success(
                        handleShareText(
                            text = text,
                            phone = phone,
                            preferWhatsApp = preferWhatsApp,
                        ),
                    )
                }

                "saveImage" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName") ?: "smart_khata_bill.png"
                    if (bytes == null || bytes.isEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    ioExecutor.execute {
                        val saved = handleSaveImage(bytes, fileName)
                        runOnUiThread { result.success(saved) }
                    }
                }

                "saveDownloadFile" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName") ?: "smart_khata_backup.skbak"
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    if (bytes == null || bytes.isEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    ioExecutor.execute {
                        val saved = handleSaveDownloadFile(bytes, fileName, mimeType)
                        runOnUiThread { result.success(saved) }
                    }
                }

                "pickBackupFile" -> {
                    if (pendingPickResult != null) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    pendingPickResult = result
                    try {
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                        }
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, REQ_PICK_BACKUP)
                    } catch (_: Exception) {
                        pendingPickResult = null
                        result.success(null)
                    }
                }

                "dialPhone" -> {
                    val phone = call.argument<String>("phone") ?: ""
                    result.success(handleDialPhone(phone))
                }

                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQ_PICK_BACKUP) {
            val callback = pendingPickResult
            pendingPickResult = null
            if (callback == null) return
            val pickedUri = data?.data
            if (resultCode != Activity.RESULT_OK || pickedUri == null) {
                callback.success(null)
                return
            }
            ioExecutor.execute {
                val stagedPath = stagePickedDocument(pickedUri)
                runOnUiThread { callback.success(stagedPath) }
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    private fun shareFileAsync(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
        defaultExtension: String,
        text: String,
        phone: String?,
        preferWhatsApp: Boolean,
        result: MethodChannel.Result,
    ) {
        ioExecutor.execute {
            val uri = try {
                writeSharedFile(bytes, fileName, defaultExtension)
            } catch (_: Exception) {
                null
            }
            runOnUiThread {
                if (uri == null) {
                    result.success("unavailable")
                    return@runOnUiThread
                }
                result.success(
                    launchShareIntent(
                        uri = uri,
                        mimeType = mimeType,
                        text = text,
                        phone = phone,
                        preferWhatsApp = preferWhatsApp,
                    ),
                )
            }
        }
    }

    private fun stagePickedDocument(uri: Uri): String? {
        return try {
            val dir = File(cacheDir, "restore_staging")
            if (!dir.exists()) dir.mkdirs()
            val staged = File(dir, "staged_backup.skbak")
            if (staged.exists()) staged.delete()
            var copied = 0L
            contentResolver.openInputStream(uri)?.use { input ->
                staged.outputStream().use { output ->
                    val buffer = ByteArray(16 * 1024)
                    while (true) {
                        val read = input.read(buffer)
                        if (read <= 0) break
                        copied += read
                        if (copied > MAX_RESTORE_BYTES) {
                            staged.delete()
                            return null
                        }
                        output.write(buffer, 0, read)
                    }
                }
            } ?: return null
            if (copied == 0L) {
                staged.delete()
                return null
            }
            staged.absolutePath
        } catch (_: Exception) {
            null
        }
    }

    private fun resolveWhatsAppPackage(): String? {
        val pm = packageManager
        for (pkg in listOf(WA_CONSUMER, WA_BUSINESS)) {
            val installed = try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    pm.getPackageInfo(pkg, PackageManager.PackageInfoFlags.of(0))
                } else {
                    @Suppress("DEPRECATION")
                    pm.getPackageInfo(pkg, 0)
                }
                true
            } catch (_: PackageManager.NameNotFoundException) {
                false
            }
            if (installed) return pkg
        }
        return null
    }

    private fun normalizeIndianJid(phone: String?): String? {
        if (phone.isNullOrBlank()) return null
        val digits = phone.filter { it.isDigit() }
        val full = when {
            digits.length == 10 -> "91$digits"
            digits.length == 12 && digits.startsWith("91") -> digits
            digits.length in 11..15 -> digits
            else -> return null
        }
        return "$full@s.whatsapp.net"
    }

    private fun sanitizeFileName(raw: String, defaultExtension: String): String {
        val safe = raw.replace(Regex("[^A-Za-z0-9._-]"), "_")
        if (defaultExtension.isEmpty()) return safe
        return if (safe.endsWith(defaultExtension, ignoreCase = true)) safe else "$safe$defaultExtension"
    }

    private fun writeSharedFile(
        bytes: ByteArray,
        fileName: String,
        defaultExtension: String,
    ): Uri {
        val dir = File(cacheDir, "shared_bills")
        if (!dir.exists()) dir.mkdirs()
        val existing = dir.listFiles()?.sortedByDescending { it.lastModified() } ?: emptyList()
        for (stale in existing.drop(6)) {
            stale.delete()
        }
        val out = File(dir, sanitizeFileName(fileName, defaultExtension))
        out.writeBytes(bytes)
        return FileProvider.getUriForFile(this, "$packageName.fileprovider", out)
    }

    private fun launchShareIntent(
        uri: Uri,
        mimeType: String,
        text: String,
        phone: String?,
        preferWhatsApp: Boolean,
    ): String {
        return try {
            val baseIntent = Intent(Intent.ACTION_SEND).apply {
                type = mimeType
                putExtra(Intent.EXTRA_STREAM, uri)
                if (text.isNotBlank()) putExtra(Intent.EXTRA_TEXT, text)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            if (preferWhatsApp) {
                val waPkg = resolveWhatsAppPackage()
                if (waPkg != null) {
                    val waIntent = Intent(baseIntent).apply {
                        setPackage(waPkg)
                        normalizeIndianJid(phone)?.let { putExtra("jid", it) }
                    }
                    grantUriPermission(waPkg, uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    startActivity(waIntent)
                    return "whatsapp"
                }
            }
            val chooser = Intent.createChooser(baseIntent, null)
            startActivity(chooser)
            "chooser"
        } catch (_: Exception) {
            "unavailable"
        }
    }

    private fun handleShareText(
        text: String,
        phone: String?,
        preferWhatsApp: Boolean,
    ): String {
        return try {
            val baseIntent = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_TEXT, text)
            }
            if (preferWhatsApp) {
                val waPkg = resolveWhatsAppPackage()
                if (waPkg != null) {
                    val waIntent = Intent(baseIntent).apply {
                        setPackage(waPkg)
                        normalizeIndianJid(phone)?.let { putExtra("jid", it) }
                    }
                    startActivity(waIntent)
                    return "whatsapp"
                }
            }
            startActivity(Intent.createChooser(baseIntent, null))
            "chooser"
        } catch (_: Exception) {
            "unavailable"
        }
    }

    private fun handleSaveImage(bytes: ByteArray, fileName: String): Boolean {
        val safeName = sanitizeFileName(fileName, ".png")
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Images.Media.DISPLAY_NAME, safeName)
                    put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                    put(
                        MediaStore.Images.Media.RELATIVE_PATH,
                        "${Environment.DIRECTORY_PICTURES}/SmartKhata",
                    )
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
                val resolver = contentResolver
                val uri = resolver.insert(
                    MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                    values,
                ) ?: return false
                resolver.openOutputStream(uri)?.use { stream ->
                    stream.write(bytes)
                } ?: return false
                values.clear()
                values.put(MediaStore.Images.Media.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
                true
            } else {
                val dir = File(
                    getExternalFilesDir(Environment.DIRECTORY_PICTURES) ?: filesDir,
                    "SmartKhata",
                )
                if (!dir.exists()) dir.mkdirs()
                File(dir, safeName).writeBytes(bytes)
                true
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun handleSaveDownloadFile(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
    ): Boolean {
        val safeName = sanitizeFileName(fileName, "")
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, safeName)
                    put(MediaStore.Downloads.MIME_TYPE, mimeType)
                    put(
                        MediaStore.Downloads.RELATIVE_PATH,
                        "${Environment.DIRECTORY_DOWNLOADS}/SmartKhata",
                    )
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
                val resolver = contentResolver
                val uri = resolver.insert(
                    MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                    values,
                ) ?: return false
                resolver.openOutputStream(uri)?.use { stream ->
                    stream.write(bytes)
                } ?: return false
                values.clear()
                values.put(MediaStore.Downloads.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
                true
            } else {
                val dir = File(
                    getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: filesDir,
                    "SmartKhata",
                )
                if (!dir.exists()) dir.mkdirs()
                File(dir, safeName).writeBytes(bytes)
                true
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun handleDialPhone(phone: String): Boolean {
        val clean = phone.filter { it.isDigit() || it == '+' }
        if (clean.isEmpty()) return false
        return try {
            val intent = Intent(Intent.ACTION_DIAL, Uri.parse("tel:$clean"))
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }
}
