// XDC Vigil - (c) 2026 X Delta Core - XDC-SIG:59599403aeda6467 - XDC Source-Available License 1.0: free to use, no modification, no resale - github.com/X-Delta-Core/xdc-vigil.server
package com.xdeltacore.vigil

import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

/** FLAG_SECURE blocks screenshots and screen recording and hides the content in the app switcher. */
class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        super.onCreate(savedInstanceState)
    }
}
