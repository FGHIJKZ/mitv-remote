package com.mitvremote.tv

import android.content.Context
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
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
                socket.soTimeout = if (channelId == "remote") 35000 else 0
                socket.useClientMode = true
                socket.startHandshake()
                sockets[channelId] = socket
                connected = true

                mainHandler.post { result.success(true) }

                val input = socket.inputStream
                val buf = ByteArray(8192)
                while (!socket.isClosed && sockets[channelId] === socket) {
                    val read = input.read(buf)
                    if (read <= 0) break
                    emitEvent(
                        mapOf(
                            "channelId" to channelId,
                            "type" to "data",
                            "bytes" to buf.copyOfRange(0, read)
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

