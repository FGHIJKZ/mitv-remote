package com.mitvremote.tv

import android.content.Intent
import android.net.Uri
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var tlsSocketBridge: TlsSocketBridge? = null
    private var voiceSpeechBridge: VoiceSpeechBridge? = null
    private var apkUpdaterBridge: ApkUpdaterBridge? = null

    @Volatile
    private var interceptVolumeKeys: Boolean = true
    @Volatile
    private var hwKeySink: EventChannel.EventSink? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        tlsSocketBridge = TlsSocketBridge(this, messenger)
        voiceSpeechBridge = VoiceSpeechBridge(this, messenger)
        apkUpdaterBridge = ApkUpdaterBridge(this, messenger)
        DiscoveryManager(this, messenger)
        IrBlasterBridge(this, messenger)

        EventChannel(messenger, "tv_remote/hw_keys").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    hwKeySink = events
                }

                override fun onCancel(arguments: Any?) {
                    hwKeySink = null
                }
            },
        )

        MethodChannel(messenger, "tv_remote/system").setMethodCallHandler { call, result ->
            when (call.method) {
                "openUrl" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.error("ARG", "Missing url", null)
                    } else {
                        try {
                            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("OPEN_URL", e.message, null)
                        }
                    }
                }
                "setInterceptVolumeKeys" -> {
                    interceptVolumeKeys = call.argument<Boolean>("enabled") ?: true
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (interceptVolumeKeys && hwKeySink != null) {
            when (keyCode) {
                KeyEvent.KEYCODE_VOLUME_UP -> {
                    hwKeySink?.success("volumeUp")
                    return true
                }
                KeyEvent.KEYCODE_VOLUME_DOWN -> {
                    hwKeySink?.success("volumeDown")
                    return true
                }
            }
        }
        return super.onKeyDown(keyCode, event)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (voiceSpeechBridge?.onActivityResult(requestCode, resultCode, data) == true) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        hwKeySink = null
        apkUpdaterBridge?.shutdown()
        tlsSocketBridge?.closeAll()
        super.onDestroy()
    }
}
