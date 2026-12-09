package com.mitvremote.tv

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.pm.PackageManager
import android.media.AudioFormat
import android.media.AudioRecord
import android.media.MediaRecorder
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

class VoiceRecorderBridge(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    companion object {
        const val REQUEST_RECORD_AUDIO = 4109
        private const val SAMPLE_RATE = 8000
        private const val CHANNEL_CONFIG = AudioFormat.CHANNEL_IN_MONO
        private const val AUDIO_FORMAT = AudioFormat.ENCODING_PCM_16BIT
        private const val CHUNK_BYTES = 4096 // 256ms of 8kHz 16-bit mono PCM; Dart batches >= 8192 bytes
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val isRecording = AtomicBoolean(false)
    private var eventSink: EventChannel.EventSink? = null
    private var pendingStartResult: MethodChannel.Result? = null
    private var audioRecord: AudioRecord? = null
    private var recordThread: Thread? = null

    init {
        MethodChannel(messenger, "tv_remote/voice").setMethodCallHandler(this)
        EventChannel(messenger, "tv_remote/voice_events").setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> handleStart(result)
            "stop" -> {
                stopRecording()
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    private fun handleStart(result: MethodChannel.Result) {
        val granted = ContextCompat.checkSelfPermission(
            activity,
            Manifest.permission.RECORD_AUDIO,
        ) == PackageManager.PERMISSION_GRANTED

        if (granted) {
            result.success(startRecordingInternal())
            return
        }

        pendingStartResult?.success(false)
        pendingStartResult = result
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(Manifest.permission.RECORD_AUDIO),
            REQUEST_RECORD_AUDIO,
        )
    }

    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode != REQUEST_RECORD_AUDIO) return false
        val pending = pendingStartResult ?: return true
        pendingStartResult = null
        val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        if (granted) {
            pending.success(startRecordingInternal())
        } else {
            pending.success(false)
        }
        return true
    }

    @SuppressLint("MissingPermission")
    private fun startRecordingInternal(): Boolean {
        stopRecording()
        val minBuf = AudioRecord.getMinBufferSize(SAMPLE_RATE, CHANNEL_CONFIG, AUDIO_FORMAT)
        if (minBuf <= 0) return false
        val bufferSize = maxOf(minBuf * 2, CHUNK_BYTES * 4)

        val sources = intArrayOf(
            MediaRecorder.AudioSource.MIC,
            MediaRecorder.AudioSource.VOICE_RECOGNITION,
        )
        var recorder: AudioRecord? = null
        for (src in sources) {
            val candidate = try {
                AudioRecord(src, SAMPLE_RATE, CHANNEL_CONFIG, AUDIO_FORMAT, bufferSize)
            } catch (_: Exception) {
                null
            }
            if (candidate != null && candidate.state == AudioRecord.STATE_INITIALIZED) {
                recorder = candidate
                break
            }
            candidate?.release()
        }
        if (recorder == null) return false

        audioRecord = recorder
        isRecording.set(true)
        try {
            recorder.startRecording()
        } catch (_: Exception) {
            isRecording.set(false)
            recorder.release()
            audioRecord = null
            return false
        }

        recordThread = Thread({
            val buf = ByteArray(CHUNK_BYTES)
            while (isRecording.get()) {
                val read = recorder.read(buf, 0, buf.size)
                if (read > 0) {
                    val chunk = buf.copyOf(read)
                    mainHandler.post { eventSink?.success(chunk) }
                } else if (read < 0) {
                    break
                }
            }
        }, "tv-remote-voice-capture").apply { start() }

        return true
    }

    fun stopRecording() {
        isRecording.set(false)
        val recorder = audioRecord
        audioRecord = null
        if (recorder != null) {
            try {
                if (recorder.recordingState == AudioRecord.RECORDSTATE_RECORDING) {
                    recorder.stop()
                }
            } catch (_: Exception) {
            }
            try {
                recorder.release()
            } catch (_: Exception) {
            }
        }
        recordThread = null
    }
}
