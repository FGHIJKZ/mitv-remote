package com.mitvremote.tv

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.net.InetSocketAddress
import java.security.cert.X509Certificate
import java.security.interfaces.RSAPublicKey
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import javax.net.ssl.SSLSocket

class TlsSocketBridge(
    context: Context,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val certManager = TlsCertManager(context)
    private val mainHandler = Handler(Looper.getMainLooper())
    private val ioExecutor = Executors.newCachedThreadPool()
    private val sockets = ConcurrentHashMap<String, SSLSocket>()

    @Volatile
    private var eventSink: EventChannel.EventSink? = null

    init {
        MethodChannel(messenger, "tv_remote/tls").setMethodCallHandler(this)
        EventChannel(messenger, "tv_remote/tls_events").setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    private fun emitEvent(payload: Map<String, Any?>) {
        mainHandler.post {
            eventSink?.success(payload)
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "connect" -> {
                val channelId = call.argument<String>("channelId") ?: return result.error("ARG", "Missing channelId", null)
                val host = call.argument<String>("host") ?: return result.error("ARG", "Missing host", null)
                val port = call.argument<Int>("port") ?: return result.error("ARG", "Missing port", null)
                connect(channelId, host, port, result)
            }
            "send" -> {
                val channelId = call.argument<String>("channelId") ?: return result.error("ARG", "Missing channelId", null)
                val bytes = call.argument<ByteArray>("bytes") ?: return result.error("ARG", "Missing bytes", null)
                send(channelId, bytes, result)
            }
            "close" -> {
                val channelId = call.argument<String>("channelId") ?: return result.error("ARG", "Missing channelId", null)
                closeSocket(channelId)
                result.success(null)
            }
            "getCertParams" -> {
                val channelId = call.argument<String>("channelId") ?: return result.error("ARG", "Missing channelId", null)
                val socket = sockets[channelId]
                if (socket == null) {
                    result.error("NOT_CONNECTED", "Socket $channelId not connected", null)
                    return
                }
                try {
                    val (cMod, cExp) = certManager.getClientModulusAndExponent()
                    val peerCert = socket.session.peerCertificates.firstOrNull() as? X509Certificate
                    val serverPub = peerCert?.publicKey as? RSAPublicKey
                    if (serverPub == null) {
                        result.error("CERT", "TV RSA certificate unavailable", null)
                        return
                    }
                    result.success(
                        mapOf(
                            "clientModulus" to cMod,
                            "clientExponent" to cExp,
                            "serverModulus" to serverPub.modulus.toByteArray(),
                            "serverExponent" to serverPub.publicExponent.toByteArray()
                        )
                    )
                } catch (e: Exception) {
                    result.error("CERT", e.message, null)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun connect(channelId: String, host: String, port: Int, result: MethodChannel.Result) {
        ioExecutor.execute {
            closeSocket(channelId)
            var socket: SSLSocket? = null
            var connected = false
            try {
                val factory = certManager.createSocketFactory()
                socket = factory.createSocket() as SSLSocket
                socket.keepAlive = true
                socket.tcpNoDelay = true
                socket.connect(InetSocketAddress(host, port), 5000)
                // Generous timeout (65s) so brief Wi-Fi hiccups never falsely kill a healthy session.
                socket.soTimeout = if (channelId == "remote") 65000 else 0
                socket.useClientMode = true
                socket.startHandshake()
                sockets[channelId] = socket
                connected = true

                mainHandler.post { result.success(true) }

                val input = socket.inputStream
                val buf = ByteArray(8192)
                val pingAccumulator = if (channelId == "remote") ByteArrayOutputStream() else null

                while (!socket.isClosed && sockets[channelId] === socket) {
                    val read = input.read(buf)
                    if (read <= 0) break
                    val chunk = buf.copyOfRange(0, read)

                    // Auto-reply to Android TV RemotePingRequest (field 8) directly on the IO thread
                    // (<1ms) so the TV never disconnects after 3 missed pings while Flutter is paused.
                    if (pingAccumulator != null) {
                        handleNativePingKeepalive(socket, pingAccumulator, chunk)
                    }

                    emitEvent(
                        mapOf(
                            "channelId" to channelId,
                            "type" to "data",
                            "bytes" to chunk
                        )
                    )
                }
            } catch (e: Exception) {
                val isStillCurrent = socket != null && sockets[channelId] === socket
                if (!connected) {
                    mainHandler.post { result.error("CONNECT", e.message ?: "TLS connect failed", null) }
                } else if (isStillCurrent) {
                    emitEvent(
                        mapOf(
                            "channelId" to channelId,
                            "type" to "error",
                            "message" to (e.message ?: "Connection error")
                        )
                    )
                }
            } finally {
                val wasCurrent = socket != null && sockets.remove(channelId, socket)
                try {
                    socket?.close()
                } catch (_: Exception) {
                }
                if (connected && wasCurrent) {
                    emitEvent(
                        mapOf(
                            "channelId" to channelId,
                            "type" to "closed"
                        )
                    )
                }
            }
        }
    }

    private fun handleNativePingKeepalive(
        socket: SSLSocket,
        acc: ByteArrayOutputStream,
        chunk: ByteArray
    ) {
        acc.write(chunk)
        val data = acc.toByteArray()
        var offset = 0
        while (offset < data.size) {
            val lenRes = decodeVarint(data, offset) ?: break
            val frameStart = offset + lenRes.second
            val frameEnd = frameStart + lenRes.first
            if (frameEnd > data.size || lenRes.first < 0) break
            val pingVal = extractPingRequestVal1(data, frameStart, frameEnd)
            if (pingVal != null) {
                val reply = encodeFramedPingResponse(pingVal)
                try {
                    synchronized(socket) {
                        socket.outputStream.write(reply)
                        socket.outputStream.flush()
                    }
                } catch (_: Exception) {
                }
            }
            offset = frameEnd
        }
        if (offset > 0) {
            acc.reset()
            if (offset < data.size) {
                acc.write(data, offset, data.size - offset)
            }
        }
    }

    private fun extractPingRequestVal1(data: ByteArray, start: Int, end: Int): Int? {
        var i = start
        while (i < end) {
            val tagRes = decodeVarint(data, i) ?: return null
            i += tagRes.second
            val fieldNum = tagRes.first ushr 3
            val wireType = tagRes.first and 0x7
            when (wireType) {
                0 -> {
                    val v = decodeVarint(data, i) ?: return null
                    i += v.second
                }
                1 -> i += 8
                2 -> {
                    val l = decodeVarint(data, i) ?: return null
                    i += l.second
                    val subEnd = i + l.first
                    if (subEnd > end) return null
                    if (fieldNum == 8) {
                        // RemotePingRequest: field 1 = int32 val1 (defaults to 0 in proto3)
                        var j = i
                        var val1 = 0
                        while (j < subEnd) {
                            val subTag = decodeVarint(data, j) ?: break
                            j += subTag.second
                            val subField = subTag.first ushr 3
                            val subWire = subTag.first and 0x7
                            if (subWire == 0) {
                                val sv = decodeVarint(data, j) ?: break
                                j += sv.second
                                if (subField == 1) val1 = sv.first
                            } else if (subWire == 2) {
                                val sl = decodeVarint(data, j) ?: break
                                j += sl.second + sl.first
                            } else {
                                break
                            }
                        }
                        return val1
                    }
                    i = subEnd
                }
                5 -> i += 4
                else -> return null
            }
        }
        return null
    }

    private fun encodeFramedPingResponse(val1: Int): ByteArray {
        val inner = ByteArrayOutputStream()
        // field 1 (varint) = val1
        writeVarint(inner, (1 shl 3) or 0)
        writeVarint(inner, val1)
        val innerBytes = inner.toByteArray()

        val outer = ByteArrayOutputStream()
        // field 9 (length-delimited) = RemotePingResponse
        writeVarint(outer, (9 shl 3) or 2)
        writeVarint(outer, innerBytes.size)
        outer.write(innerBytes)
        val payload = outer.toByteArray()

        val framed = ByteArrayOutputStream()
        writeVarint(framed, payload.size)
        framed.write(payload)
        return framed.toByteArray()
    }

    private fun decodeVarint(data: ByteArray, offset: Int): Pair<Int, Int>? {
        var result = 0
        var shift = 0
        var i = offset
        while (i < data.size && shift < 32) {
            val b = data[i++].toInt() and 0xFF
            result = result or ((b and 0x7F) shl shift)
            if ((b and 0x80) == 0) return Pair(result, i - offset)
            shift += 7
        }
        return null
    }

    private fun writeVarint(out: ByteArrayOutputStream, value: Int) {
        var v = value
        while (v and 0x7F.inv() != 0) {
            out.write((v and 0x7F) or 0x80)
            v = v ushr 7
        }
        out.write(v and 0x7F)
    }

    private fun send(channelId: String, bytes: ByteArray, result: MethodChannel.Result) {
        val socket = sockets[channelId]
        if (socket == null || socket.isClosed) {
            result.error("NOT_CONNECTED", "Socket $channelId closed", null)
            return
        }
        ioExecutor.execute {
            try {
                synchronized(socket) {
                    socket.outputStream.write(bytes)
                    socket.outputStream.flush()
                }
                mainHandler.post { result.success(null) }
            } catch (e: Exception) {
                mainHandler.post { result.error("SEND", e.message, null) }
            }
        }
    }

    fun closeSocket(channelId: String) {
        sockets.remove(channelId)?.let {
            try {
                it.close()
            } catch (_: Exception) {
            }
        }
    }

    fun closeAll() {
        sockets.keys.toList().forEach { closeSocket(it) }
        ioExecutor.shutdownNow()
    }
}
