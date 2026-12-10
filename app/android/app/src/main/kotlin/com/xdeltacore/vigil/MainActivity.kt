// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:59599403aeda6467 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
package com.xdeltacore.vigil

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** FLAG_SECURE blocks screenshots and screen recording and hides the content in the app switcher. */
class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // "Abrir o Tailscale" (lib/widgets/private_network.dart): opens an allowed app if it is installed.
        // Only packages listed in <queries> in AndroidManifest.xml are visible, and only these may be opened.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "xdc.vigil/apps").setMethodCallHandler { call, result ->
            if (call.method == "settings") {
                // This app's page in the system settings (camera permission after a refusal).
                startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                result.success(null)
                return@setMethodCallHandler
            }
            val pkg = call.argument<String>("package")
            if (call.method != "open" || pkg !in setOf("com.tailscale.ipn")) {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val launch = packageManager.getLaunchIntentForPackage(pkg!!)
            if (launch == null) {
                result.success(false)
            } else {
                startActivity(launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                result.success(true)
            }
        }
        // Updater (lib/update/updater.dart): hands an APK that Rust has already verified against the signed
        // release manifest to the system installer. Android then checks that the APK is signed with the same
        // certificate as the installed app before it replaces it.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "xdc.vigil/update").setMethodCallHandler { call, result ->
            if (call.method != "installApk") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val path = call.argument<String>("path")
            val file = path?.let { File(it) }
            // Only files in this app's own cache folder.
            if (file == null || !file.isFile || !file.canonicalPath.startsWith(cacheDir.canonicalPath + File.separator) || !file.name.endsWith(".apk")) {
                result.error("bad_path", "APK not found", null)
                return@setMethodCallHandler
            }
            val incoming = packageManager.getPackageArchiveInfo(file.absolutePath, 0)
            if (incoming?.packageName != packageName) {
                result.error("wrong_package", "O APK não pertence à Vigil instalada.", null)
                return@setMethodCallHandler
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !packageManager.canRequestPackageInstalls()) {
                // The user must allow "Install unknown apps" for Vigil once; open that setting.
                startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName")))
                result.error("needs_permission", "Allow Vigil to install apps, then try again", null)
                return@setMethodCallHandler
            }
            val uri = FileProvider.getUriForFile(this, "$packageName.updates", file)
            val intent = Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            result.success(null)
        }
    }
}
