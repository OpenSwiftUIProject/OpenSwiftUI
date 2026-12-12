package org.openswiftui.android

import android.content.pm.ActivityInfo
import android.content.pm.ApplicationInfo
import android.os.Bundle
import android.system.Os
import android.system.OsConstants
import com.flowkey.uikit.UIKitActivity

/** The main activity of apps that Swift Bundler builds with OpenSwiftUIAndroidHost. */
class MainActivity : UIKitActivity() {
    // Swift Bundler generates the shim library, which forwards to the Swift entry point.
    private external fun setup()

    override fun onCreate(savedInstanceState: Bundle?) {
        System.loadLibrary("shim")
        if (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0 &&
            intent.getBooleanExtra("printTree", false)) {
            Os.setenv("OPENSWIFTUI_PRINT_TREE", "1", true)
            val output = Os.open(
                "${filesDir.absolutePath}/display-list.log",
                OsConstants.O_WRONLY or OsConstants.O_CREAT or OsConstants.O_TRUNC,
                384
            )
            Os.dup2(output, OsConstants.STDOUT_FILENO)
            Os.dup2(output, OsConstants.STDERR_FILENO)
            Os.close(output)
        }
        // Swift Bundler does not expose the manifest's screenOrientation attribute.
        requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
        setup()
        super.onCreate(savedInstanceState)
    }
}
