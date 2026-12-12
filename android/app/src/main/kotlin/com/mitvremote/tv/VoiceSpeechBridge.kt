package com.mitvremote.tv

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.speech.RecognizerIntent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class VoiceSpeechBridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val REQUEST_SPEECH = 4210
    }

    private var pendingResult: MethodChannel.Result? = null

    init {
        MethodChannel(messenger, "tv_remote/voice").setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "recognizeSpeech" -> {
                val prompt = call.argument<String>("prompt") ?: "พูดคำสั่งหรือคำค้นหาสำหรับทีวี..."
                val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, "th-TH")
                    putExtra(RecognizerIntent.EXTRA_PROMPT, prompt)
                    putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
                }
                pendingResult?.success(null)
                pendingResult = result
                try {
                    activity.startActivityForResult(intent, REQUEST_SPEECH)
                } catch (_: ActivityNotFoundException) {
                    pendingResult = null
                    result.error("NO_SPEECH", "เครื่องนี้ไม่มีบริการรับรู้เสียงพูดของ Google", null)
                } catch (e: Exception) {
                    pendingResult = null
                    result.error("SPEECH_ERR", e.message, null)
                }
            }
            else -> result.notImplemented()
        }
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_SPEECH) return false
        val pending = pendingResult ?: return true
        pendingResult = null
        if (resultCode == Activity.RESULT_OK && data != null) {
            val matches = data.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
            pending.success(matches?.firstOrNull())
        } else {
            pending.success(null)
        }
        return true
    }
}
