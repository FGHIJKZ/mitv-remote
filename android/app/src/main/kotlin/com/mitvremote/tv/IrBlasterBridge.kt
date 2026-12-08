package com.mitvremote.tv

import android.content.Context
import android.hardware.ConsumerIrManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class IrBlasterBridge(
    context: Context,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler {

    private val irManager = context.getSystemService(Context.CONSUMER_IR_SERVICE) as? ConsumerIrManager

    init {
        MethodChannel(messenger, "tv_remote/ir").setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "hasIrEmitter" -> {
                result.success(irManager?.hasIrEmitter() == true)
            }
            "transmit" -> {
                val freq = call.argument<Int>("frequency") ?: 38000
                val patternList = call.argument<List<Int>>("pattern")
                if (irManager == null || !irManager.hasIrEmitter()) {
                    result.error("NO_IR", "Device does not have an IR emitter", null)
                    return
                }
                if (patternList == null || patternList.isEmpty()) {
                    result.error("ARG", "Empty IR pattern", null)
                    return
                }
                try {
                    irManager.transmit(freq, patternList.toIntArray())
                    result.success(true)
                } catch (e: Exception) {
                    result.error("IR_ERR", e.message, null)
                }
            }
            else -> result.notImplemented()
        }
    }
}

