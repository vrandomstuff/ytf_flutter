package io.github.vtf6259.ytf_flutter

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    companion object {
        init {
            System.loadLibrary("ytf_core")
        }
    }
}
