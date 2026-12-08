package com.mitvremote.tv

import android.content.Context
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.net.wifi.WifiManager
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.HttpURLConnection
import java.net.Inet4Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.NetworkInterface
import java.net.Socket
import java.net.URL
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

class DiscoveryManager(
    private val context: Context,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler {

    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor = Executors.newCachedThreadPool()

    init {
        MethodChannel(messenger, "tv_remote/discovery").setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "scan" -> {
                executor.execute {
                    val found = performScan()
                    mainHandler.post { result.success(found) }
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun performScan(): List<Map<String, Any?>> {
        val results = ConcurrentHashMap<String, MutableMap<String, Any?>>()
        val wifi = context.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
        val lock = wifi?.createMulticastLock("tv_remote_discovery")?.apply {
            setReferenceCounted(true)
            acquire()
        }

        val nsd = context.getSystemService(Context.NSD_SERVICE) as? NsdManager
        var discoveryListener: NsdManager.DiscoveryListener? = null
        val resolveQueue = Executors.newSingleThreadExecutor()

        try {
            if (nsd != null) {
                discoveryListener = object : NsdManager.DiscoveryListener {
                    override fun onDiscoveryStarted(serviceType: String) {}
                    override fun onStopDiscoveryFailed(serviceType: String, errorCode: Int) {}
                    override fun onStartDiscoveryFailed(serviceType: String, errorCode: Int) {}
                    override fun onDiscoveryStopped(serviceType: String) {}
                    override fun onServiceLost(serviceInfo: NsdServiceInfo) {}
                    override fun onServiceFound(serviceInfo: NsdServiceInfo) {
                        resolveQueue.execute {
                            val latch = CountDownLatch(1)
                            @Suppress("DEPRECATION")
                            nsd.resolveService(serviceInfo, object : NsdManager.ResolveListener {
                                override fun onResolveFailed(info: NsdServiceInfo, code: Int) {
                                    latch.countDown()
                                }

                                override fun onServiceResolved(info: NsdServiceInfo) {
                                    @Suppress("DEPRECATION")
                                    val ip = info.host?.hostAddress
                                    if (!ip.isNullOrBlank()) {
                                        val entry = results.getOrPut(ip) { mutableMapOf("ip" to ip) }
                                        entry["name"] = info.serviceName
                                        entry["supportsAndroidTvRemote"] = true
                                    }
                                    latch.countDown()
                                }
                            })
                            latch.await(1500, TimeUnit.MILLISECONDS)
                        }
                    }
                }
                try {
                    nsd.discoverServices("_androidtvremote2._tcp.", NsdManager.PROTOCOL_DNS_SD, discoveryListener)
                } catch (_: Exception) {
                    discoveryListener = null
                }
            }

            // SSDP multicast scan in parallel
            scanSsdp(results)

            // Fetch DIAL device XML for any discovered SSDP LOCATION
            results.values.toList().forEach { entry ->
                val loc = entry["location"] as? String
                if (!loc.isNullOrBlank()) {
                    fetchXml(loc)?.let { xml -> entry["xml"] = xml }
                }
            }

            // Fallback: if neither mDNS nor SSDP found a port-6467 Android TV, probe local /24 subnet
            val hasAtv = results.values.any { (it["supportsAndroidTvRemote"] as? Boolean) == true }
            if (!hasAtv) {
                probeLocalSubnetPort6467(results)
            }
        } finally {
            if (nsd != null && discoveryListener != null) {
                try {
                    nsd.stopServiceDiscovery(discoveryListener)
                } catch (_: Exception) {
                }
            }
            resolveQueue.shutdownNow()
            if (lock?.isHeld == true) {
                lock.release()
            }
        }

        return results.values.toList()
    }

    private fun scanSsdp(results: ConcurrentHashMap<String, MutableMap<String, Any?>>) {
        var socket: DatagramSocket? = null
        try {
            socket = DatagramSocket()
            socket.soTimeout = 400
            val group = InetAddress.getByName("239.255.255.250")
            val queries = listOf(
                "M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: \"ssdp:discover\"\r\nMX: 2\r\nST: urn:dial-multiscreen-org:service:dial:1\r\n\r\n",
                "M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: \"ssdp:discover\"\r\nMX: 2\r\nST: ssdp:all\r\n\r\n"
            )
            for (q in queries) {
                val bytes = q.toByteArray(Charsets.US_ASCII)
                socket.send(DatagramPacket(bytes, bytes.size, group, 1900))
            }

            val deadline = System.currentTimeMillis() + 2400
            val buf = ByteArray(4096)
            while (System.currentTimeMillis() < deadline) {
                try {
                    val packet = DatagramPacket(buf, buf.size)
                    socket.receive(packet)
                    val ip = packet.address?.hostAddress ?: continue
                    val raw = String(packet.data, 0, packet.length, Charsets.UTF_8)
                    val entry = results.getOrPut(ip) { mutableMapOf("ip" to ip) }
                    entry["ssdpRaw"] = raw
                    raw.lineSequence().forEach { line ->
                        if (line.startsWith("LOCATION:", ignoreCase = true)) {
                            entry["location"] = line.substringAfter(":").trim()
                        }
                    }
                    if (raw.contains("Chromecast", ignoreCase = true) || raw.contains("dial", ignoreCase = true)) {
                        if (isPortOpen(ip, 6467, 250)) {
                            entry["supportsAndroidTvRemote"] = true
                        }
                    }
                } catch (_: Exception) {
                    // Timeout waiting for next packet
                }
            }
        } catch (_: Exception) {
        } finally {
            socket?.close()
        }
    }

    private fun probeLocalSubnetPort6467(results: ConcurrentHashMap<String, MutableMap<String, Any?>>) {
        val localIp = findLocalIpv4() ?: return
        val prefix = localIp.substringBeforeLast(".")
        val pool = Executors.newFixedThreadPool(32)
        val latch = CountDownLatch(254)
        for (i in 1..254) {
            val ip = "$prefix.$i"
            if (ip == localIp) {
                latch.countDown()
                continue
            }
            pool.execute {
                try {
                    if (isPortOpen(ip, 6467, 180)) {
                        val entry = results.getOrPut(ip) { mutableMapOf("ip" to ip) }
                        entry["supportsAndroidTvRemote"] = true
                        fetchXml("http://$ip:8008/ssdp/device-desc.xml")?.let { xml ->
                            entry["xml"] = xml
                        }
                    }
                } finally {
                    latch.countDown()
                }
            }
        }
        latch.await(3000, TimeUnit.MILLISECONDS)
        pool.shutdownNow()
    }

    private fun findLocalIpv4(): String? {
        return try {
            NetworkInterface.getNetworkInterfaces().toList()
                .filter { it.isUp && !it.isLoopback }
                .flatMap { it.inetAddresses.toList() }
                .filterIsInstance<Inet4Address>()
                .firstOrNull { !it.isLoopbackAddress && it.isSiteLocalAddress }
                ?.hostAddress
        } catch (_: Exception) {
            null
        }
    }

    private fun isPortOpen(ip: String, port: Int, timeoutMs: Int): Boolean {
        return try {
            Socket().use { s ->
                s.connect(InetSocketAddress(ip, port), timeoutMs)
                true
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun fetchXml(urlStr: String): String? {
        return try {
            val conn = (URL(urlStr).openConnection() as HttpURLConnection).apply {
                connectTimeout = 1000
                readTimeout = 1000
                requestMethod = "GET"
            }
            conn.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() }
        } catch (_: Exception) {
            null
        }
    }
}

