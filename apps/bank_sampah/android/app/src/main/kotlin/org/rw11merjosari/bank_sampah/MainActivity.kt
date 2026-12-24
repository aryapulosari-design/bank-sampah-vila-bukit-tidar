package org.rw11merjosari.bank_sampah

import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.URL
import java.security.MessageDigest
import javax.net.ssl.HttpsURLConnection

class MainActivity : FlutterActivity() {
    private val apk get() = File(cacheDir, "rw11-update/release.apk")
    private var downloading = false
    private var awaitingPermission: MethodChannel.Result? = null

    @Suppress("DEPRECATION")
    private fun code(info: PackageInfo) =
        if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()

    @Suppress("DEPRECATION")
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        if (packageName != "org.rw11merjosari.bank_sampah") return
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rw11/updates")
            .setMethodCallHandler { call, reply ->
                val current = packageManager.getPackageInfo(packageName, PackageManager.GET_SIGNATURES)
                when (call.method) {
                    "installed" -> reply.success(mapOf("code" to code(current), "version" to current.versionName))
                    "update" -> {
                        val version = call.argument<String>("version") ?: ""
                        val next = call.argument<Int>("code") ?: 0
                        val hash = call.argument<String>("sha256") ?: ""
                        if (downloading || awaitingPermission != null || next <= code(current) ||
                            !version.matches(Regex("""\d{1,6}\.\d{1,6}\.\d{1,6}""")) ||
                            !hash.matches(Regex("[0-9a-f]{64}"))) {
                            reply.error("invalid", null, null)
                        } else {
                            downloading = true
                            Thread {
                                val ok = runCatching {
                                    download(version, hash)
                                    val archive = checkNotNull(packageManager.getPackageArchiveInfo(
                                        apk.path, PackageManager.GET_SIGNATURES))
                                    check(archive.packageName == packageName && archive.versionName == version)
                                    check(code(archive) == next.toLong())
                                    check(!current.signatures.isNullOrEmpty() &&
                                        current.signatures.contentEquals(archive.signatures))
                                }.isSuccess
                                if (!ok) apk.delete()
                                runOnUiThread {
                                    downloading = false
                                    if (!ok || isFinishing || isDestroyed) {
                                        reply.error("download", null, null)
                                    } else if (Build.VERSION.SDK_INT >= 26 && !packageManager.canRequestPackageInstalls()) {
                                        awaitingPermission = reply
                                        try {
                                            startActivityForResult(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                                Uri.parse("package:$packageName")), 711)
                                        } catch (_: Exception) {
                                            awaitingPermission = null
                                            reply.error("permission", null, null)
                                        }
                                    } else install(reply)
                                }
                            }.start()
                        }
                    }
                    else -> reply.notImplemented()
                }
            }
    }

    private fun download(version: String, hash: String) {
        val address = "https://raw.githubusercontent.com/aryapulosari-design/bank-sampah-vila-bukit-tidar/android-rw11/Bank-Sampah-RW11-$version.apk"
        val connection = URL(address).openConnection() as HttpsURLConnection
        connection.connectTimeout = 15000
        connection.readTimeout = 40000
        connection.instanceFollowRedirects = false
        try {
            check(connection.responseCode == 200)
            apk.parentFile?.mkdirs()
            val digest = MessageDigest.getInstance("SHA-256")
            connection.inputStream.buffered().use { input ->
                apk.outputStream().buffered().use { output ->
                    val buf = ByteArray(65536)
                    var total = 0L
                    while (true) {
                        val n = input.read(buf)
                        if (n < 0) break
                        total += n
                        check(total <= 100L * 1024 * 1024)
                        output.write(buf, 0, n)
                        digest.update(buf, 0, n)
                    }
                }
            }
            check(digest.digest().joinToString("") { "%02x".format(it) } == hash)
        } finally {
            connection.disconnect()
        }
    }

    private fun install(reply: MethodChannel.Result) {
        try {
            val uri = FileProvider.getUriForFile(this, "$packageName.updates", apk)
            startActivity(Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
            reply.success(null)
        } catch (_: Exception) {
            reply.error("installer", null, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 711) return
        val reply = awaitingPermission ?: return
        awaitingPermission = null
        if (Build.VERSION.SDK_INT >= 26 && !packageManager.canRequestPackageInstalls()) {
            reply.error("permission", null, null)
        } else install(reply)
    }
}
