package com.mitvremote.tv

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var tlsSocketBridge: TlsSocketBridge? = null
    private var voiceSpeechBridge: VoiceSpeechBridge? = null
    private var apkUpdaterBridge: ApkUpdaterBridge? = null
    private var adbWifiBridge: AdbWifiBridge? = null

    @Volatile
    private var interceptVolumeKeys: Boolean = true
    @Volatile
    private var hwKeySink: EventChannel.EventSink? = null
    @Volatile
    private var shareSink: EventChannel.EventSink? = null
    @Volatile
    private var sleepTimerSink: EventChannel.EventSink? = null
    @Volatile
    private var pendingSharedText: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureSharedIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureSharedIntent(intent)
    }

    private fun captureSharedIntent(intent: Intent?) {
        if (intent?.action != Intent.ACTION_SEND) return
        val text = intent.getStringExtra(Intent.EXTRA_TEXT)?.trim()
        if (text.isNullOrEmpty()) return
        val sink = shareSink
        if (sink != null) {
            sink.success(text)
        } else {
            pendingSharedText = text
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        tlsSocketBridge = TlsSocketBridge(this, messenger)
        voiceSpeechBridge = VoiceSpeechBridge(this, messenger)
        apkUpdaterBridge = ApkUpdaterBridge(this, messenger)
        adbWifiBridge = AdbWifiBridge(this, messenger)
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

        EventChannel(messenger, "tv_remote/share").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    shareSink = events
                }

                override fun onCancel(arguments: Any?) {
                    shareSink = null
                }
            },
        )

        EventChannel(messenger, "tv_remote/sleep_timer_events").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    sleepTimerSink = events
                    SleepTimerService.onEventListener = { payload ->
                        mainHandler.post { sleepTimerSink?.success(payload) }
                    }
                }

                override fun onCancel(arguments: Any?) {
                    sleepTimerSink = null
                    SleepTimerService.onEventListener = null
                }
            },
        )

        MethodChannel(messenger, "tv_remote/sleep_timer").setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    val secs = call.argument<Int>("seconds") ?: 0
                    if (secs <= 0) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
                    ) {
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 4216)
                    }
                    val serviceIntent = Intent(this, SleepTimerService::class.java).apply {
                        action = SleepTimerService.ACTION_START
                        putExtra(SleepTimerService.EXTRA_DURATION_SECONDS, secs)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                    result.success(true)
                }
                "cancel" -> {
                    val cancelIntent = Intent(this, SleepTimerService::class.java).apply {
                        action = SleepTimerService.ACTION_CANCEL
                    }
                    startService(cancelIntent)
                    result.success(true)
                }
                "getRemaining" -> {
                    result.success(SleepTimerService.currentRemainingSeconds())
                }
                else -> result.notImplemented()
            }
        }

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
                "getInitialSharedText" -> {
                    val text = pendingSharedText
                    pendingSharedText = null
                    result.success(text)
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
        shareSink = null
        sleepTimerSink = null
        SleepTimerService.onEventListener = null
        apkUpdaterBridge?.shutdown()
        adbWifiBridge?.shutdown()
        tlsSocketBridge?.closeAll()
        super.onDestroy()
    }
}
