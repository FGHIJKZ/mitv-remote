package com.mitvremote.tv

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Base64
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.File
import java.io.FileInputStream
import java.math.BigInteger
import java.net.InetSocketAddress
import java.net.Socket
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.PrivateKey
import java.security.interfaces.RSAPublicKey
import java.security.spec.PKCS8EncodedKeySpec
import java.util.concurrent.Executors
import javax.crypto.Cipher

class AdbWifiBridge(
    private val context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    companion object {
        private const val ADB_PORT = 5555
        private const val A_CNXN = 0x4e584e43
        private const val A_AUTH = 0x48545541
        private const val A_OPEN = 0x4e45504f
        private const val A_OKAY = 0x59414b4f
        private const val A_CLSE = 0x45534c43
        private const val A_WRTE = 0x45545257

        private const val AUTH_TOKEN = 1
        private const val AUTH_SIGNATURE = 2
        private const val AUTH_RSAPUBLICKEY = 3

        private const val ADB_VERSION = 0x01000000
        private const val ADB_MAXDATA = 4096

        // ASN.1 DigestInfo prefix for SHA-1 (required by adbd RSA auth verification).
        private val SHA1_DIGEST_INFO_PREFIX = byteArrayOf(
            0x30, 0x21, 0x30, 0x09, 0x06, 0x05, 0x2b, 0x0e,
            0x03, 0x02, 0x1a, 0x05, 0x00, 0x04, 0x14,
        )
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private val executor = Executors.newSingleThreadExecutor()

    init {
        MethodChannel(messenger, "tv_remote/adb").setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "authorize" -> {
                val host = call.argument<String>("host") ?: return result.success(false)
                executor.execute {
                    val ok = runAdbShell(host, "echo OK", authWaitMs = 25000) != null
                    mainHandler.post { result.success(ok) }
                }
            }
            "launchApp" -> {
                val host = call.argument<String>("host") ?: return result.success(false)
                val rawPkgs = call.argument<List<*>>("packages") ?: emptyList<Any>()
                val packages = rawPkgs.filterIsInstance<String>()
                    .map { it.trim() }
                    .filter { it.matches(Regex("^[A-Za-z0-9_.]+$")) }
                if (packages.isEmpty()) {
                    result.success(false)
                    return
                }
                executor.execute {
                    val cmd = buildString {
                        append("for p in ")
                        append(packages.joinToString(" "))
                        append("; do if pm path \"\$p\" >/dev/null 2>&1; then ")
                        append("monkey -p \"\$p\" -c android.intent.category.LEANBACK_LAUNCHER 1 >/dev/null 2>&1 || ")
                        append("monkey -p \"\$p\" -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; ")
                        append("echo LAUNCHED:\$p; exit 0; fi; done; echo NOT_FOUND")
                    }
                    val out = runAdbShell(host, cmd, authWaitMs = 4500)
                    val ok = out != null && out.contains("LAUNCHED:")
                    mainHandler.post { result.success(ok) }
                }
            }
            "openSettings" -> {
                val host = call.argument<String>("host") ?: return result.success(false)
                executor.execute {
                    val out = runAdbShell(
                        host,
                        "am start -a android.settings.SETTINGS >/dev/null 2>&1 && echo SETTINGS_OK",
                        authWaitMs = 4500,
                    )
                    val ok = out != null && out.contains("SETTINGS_OK")
                    mainHandler.post { result.success(ok) }
                }
            }
            "getTvStatus" -> {
                val host = call.argument<String>("host") ?: return result.success(null)
                executor.execute {
                    val cmd = "echo BL=\$(settings get global picture_backlight); " +
                        "echo BLUE=\$(settings get global picture_blue_light); " +
                        "echo POFF=\$(settings get global power_picture_off); " +
                        "echo SS=\$(settings get global sound_style); " +
                        "echo DF=\$(df -k /data | tail -n 1); " +
                        "echo RAM=\$(grep -i MemAvailable /proc/meminfo | head -n 1)"
                    val out = runAdbShell(host, cmd, authWaitMs = 4500)
                    val parsed = parseTvStatus(out)
                    mainHandler.post { result.success(parsed) }
                }
            }
            "setPictureOff" -> {
                val host = call.argument<String>("host") ?: return result.success(false)
                val off = call.argument<Boolean>("off") == true
                val flag = if (off) 0 else 1
                executor.execute {
                    val out = runAdbShell(
                        host,
                        "settings put global power_picture_off $flag && echo POFF_OK",
                        authWaitMs = 4500,
                    )
                    val ok = out != null && out.contains("POFF_OK")
                    mainHandler.post { result.success(ok) }
                }
            }
            "setBacklight" -> {
                val host = call.argument<String>("host") ?: return result.success(false)
                val value = (call.argument<Int>("value") ?: 100).coerceIn(0, 100)
                executor.execute {
                    val out = runAdbShell(
                        host,
                        "settings put global picture_backlight $value && echo BL_OK",
                        authWaitMs = 4500,
                    )
                    val ok = out != null && out.contains("BL_OK")
                    mainHandler.post { result.success(ok) }
                }
            }
            "setNightVisual" -> {
                val host = call.argument<String>("host") ?: return result.success(false)
                val backlight = (call.argument<Int>("backlight") ?: 35).coerceIn(0, 100)
                val blueLight = if (call.argument<Boolean>("blueLight") == true) 1 else 0
                executor.execute {
                    val out = runAdbShell(
                        host,
                        "settings put global picture_backlight $backlight; settings put global picture_blue_light $blueLight; echo NV_OK",
                        authWaitMs = 4500,
                    )
                    val ok = out != null && out.contains("NV_OK")
                    mainHandler.post { result.success(ok) }
                }
            }
            "setSoundPreset" -> {
                val host = call.argument<String>("host") ?: return result.success(false)
                val preset = call.argument<String>("preset") ?: "standard"
                val cmd = when (preset) {
                    "cinema" ->
                        "settings put global sound_style 2; " +
                            "settings put global sound_dts_virtual_x 1; " +
                            "settings put global dts_virtual_surround 1; " +
                            "settings put global dts_bass_enhancement 1; " +
                            "settings put global dts_dialog_clarity 1; " +
                            "settings put global sound_advanced_dolby_ap 1; " +
                            "settings put global sound_advanced_surround_virtualizer 1; " +
                            "settings put global sound_advanced_volume_leveler 0; " +
                            "echo SND_OK"
                    "voice" ->
                        "settings put global sound_style 3; " +
                            "settings put global sound_dts_virtual_x 0; " +
                            "settings put global dts_virtual_surround 0; " +
                            "settings put global dts_bass_enhancement 0; " +
                            "settings put global dts_dialog_clarity 1; " +
                            "settings put global sound_advanced_dialogue_enhancer 1; " +
                            "settings put global sound_advanced_volume_leveler 1; " +
                            "settings put global sound_advanced_surround_virtualizer 0; " +
                            "echo SND_OK"
                    "music" ->
                        "settings put global sound_style 4; " +
                            "settings put global sound_dts_virtual_x 0; " +
                            "settings put global dts_virtual_surround 0; " +
                            "settings put global dts_bass_enhancement 1; " +
                            "settings put global dts_dialog_clarity 0; " +
                            "settings put global sound_advanced_dolby_ap 1; " +
                            "settings put global sound_advanced_dialogue_enhancer 0; " +
                            "settings put global sound_advanced_volume_leveler 0; " +
                            "echo SND_OK"
                    "night" ->
                        "settings put global sound_style 3; " +
                            "settings put global sound_dts_virtual_x 0; " +
                            "settings put global dts_virtual_surround 0; " +
                            "settings put global dts_bass_enhancement 0; " +
                            "settings put global dts_dialog_clarity 1; " +
                            "settings put global sound_advanced_dialogue_enhancer 1; " +
                            "settings put global sound_advanced_volume_leveler 1; " +
                            "echo SND_OK"
                    else ->
                        "settings put global sound_style 1; " +
                            "settings put global sound_dts_virtual_x 0; " +
                            "settings put global dts_virtual_surround 0; " +
                            "settings put global dts_bass_enhancement 0; " +
                            "settings put global dts_dialog_clarity 0; " +
                            "settings put global sound_advanced_dolby_ap 0; " +
                            "settings put global sound_advanced_dialogue_enhancer 0; " +
                            "settings put global sound_advanced_surround_virtualizer 0; " +
                            "settings put global sound_advanced_volume_leveler 0; " +
                            "echo SND_OK"
                }
                executor.execute {
                    val out = runAdbShell(host, cmd, authWaitMs = 4500)
                    val ok = out != null && out.contains("SND_OK")
                    mainHandler.post { result.success(ok) }
                }
            }
            "boostTv" -> {
                val host = call.argument<String>("host") ?: return result.success(null)
                executor.execute {
                    val cmd = "echo DF1=\$(df -k /data | tail -n 1); " +
                        "pm trim-caches 999999999999 >/dev/null 2>&1; " +
                        "am kill-all >/dev/null 2>&1; " +
                        "echo BOOST_OK; " +
                        "echo DF2=\$(df -k /data | tail -n 1); " +
                        "echo RAM=\$(grep -i MemAvailable /proc/meminfo | head -n 1)"
                    val out = runAdbShell(host, cmd, authWaitMs = 7000)
                    val res = parseBoostResult(out)
                    mainHandler.post { result.success(res) }
                }
            }
            "installApk" -> {
                val host = call.argument<String>("host") ?: return result.success(mapOf("ok" to false, "message" to "Missing host"))
                val localPath = call.argument<String>("localPath") ?: return result.success(mapOf("ok" to false, "message" to "Missing APK path"))
                executor.execute {
                    val file = File(localPath)
                    if (!file.exists() || file.length() <= 0L) {
                        mainHandler.post {
                            result.success(mapOf("ok" to false, "message" to "ไม่พบไฟล์ APK"))
                        }
                        return@execute
                    }
                    val remotePath = "/data/local/tmp/mitv_remote_install.apk"
                    val pushed = pushFileViaAdbSync(host, file, remotePath)
                    if (!pushed) {
                        mainHandler.post {
                            result.success(mapOf("ok" to false, "message" to "ส่งไฟล์ APK ไปทีวีไม่สำเร็จ (ตรวจ ADB พอร์ต 5555)"))
                        }
                        return@execute
                    }
                    val out = runAdbShell(
                        host,
                        "pm install -r \"$remotePath\" 2>&1; rm -f \"$remotePath\"",
                        authWaitMs = 4500,
                        shellTimeoutMs = 90000,
                    )
                    val ok = out != null && out.contains("Success", ignoreCase = true)
                    val msg = out?.trim()?.take(200) ?: "ไม่ได้รับการตอบกลับจากทีวี"
                    mainHandler.post {
                        result.success(mapOf("ok" to ok, "message" to msg))
                    }
                }
            }
            "setVolume" -> {
                val host = call.argument<String>("host") ?: return result.success(false)
                val value = (call.argument<Int>("value") ?: 0).coerceIn(0, 100)
                executor.execute {
                    val cmd = "(media volume --stream 3 --set $value --show >/dev/null 2>&1 || " +
                        "cmd media_session volume --stream 3 --set $value --show >/dev/null 2>&1) && echo VOL_OK"
                    val out = runAdbShell(host, cmd, authWaitMs = 4500)
                    val ok = out != null && out.contains("VOL_OK")
                    mainHandler.post { result.success(ok) }
                }
            }
            "smartPlayPause" -> {
                val host = call.argument<String>("host") ?: return result.success(false)
                executor.execute {
                    val cmd = "B=\$(dumpsys audio | grep -c 'state:started.*USAGE_MEDIA'); " +
                        "ACT=\$(dumpsys media_session | grep -A 6 'active=true' | grep -o 'actions=[0-9]*' | head -n 1 | cut -d= -f2); " +
                        "if [ -n \"\$ACT\" ] && [ \$((ACT & 518)) -ne 0 ]; then " +
                        "input keyevent 85 && echo PP_MEDIA; " +
                        "else " +
                        "input keyevent 85; (sleep 0.22 2>/dev/null || sleep 1); " +
                        "A=\$(dumpsys audio | grep -c 'state:started.*USAGE_MEDIA'); " +
                        "if [ \"\$A\" != \"\$B\" ]; then echo PP_MEDIA; " +
                        "else input keyevent 23; (sleep 0.22 2>/dev/null || sleep 1); " +
                        "A2=\$(dumpsys audio | grep -c 'state:started.*USAGE_MEDIA'); " +
                        "if [ \"\$A2\" != \"\$B\" ]; then echo PP_OK1; " +
                        "else input keyevent 23 && echo PP_OK2; fi; fi; fi"
                    val out = runAdbShell(host, cmd, authWaitMs = 4500, shellTimeoutMs = 5000)
                    val ok = out != null &&
                        (out.contains("PP_MEDIA") || out.contains("PP_OK1") || out.contains("PP_OK2"))
                    mainHandler.post { result.success(ok) }
                }
            }
            "rebootTv" -> {
                val host = call.argument<String>("host") ?: return result.success(false)
                executor.execute {
                    val ok = runAdbRebootService(host, "") || runPowerShellFallback(host, "svc power reboot")
                    mainHandler.post { result.success(ok) }
                }
            }
            "shutdownTv" -> {
                val host = call.argument<String>("host") ?: return result.success(false)
                executor.execute {
                    val ok = runAdbRebootService(host, "shutdown") || runPowerShellFallback(host, "svc power shutdown")
                    mainHandler.post { result.success(ok) }
                }
            }
            else -> result.notImplemented()
        }
    }

    private data class AdbKeyMaterial(
        val privateKey: PrivateKey,
        val publicKeyPayload: ByteArray,
    )

    private fun getOrCreateAdbKey(): AdbKeyMaterial {
        val privFile = File(context.filesDir, "adb_rsa_priv.pk8")
        val pubFile = File(context.filesDir, "adb_rsa_pub.adb")
        if (privFile.exists() && pubFile.exists()) {
            try {
                val privBytes = privFile.readBytes()
                val kf = KeyFactory.getInstance("RSA")
                val privKey = kf.generatePrivate(PKCS8EncodedKeySpec(privBytes))
                val pubPayload = pubFile.readBytes()
                if (pubPayload.isNotEmpty()) {
                    return AdbKeyMaterial(privKey, pubPayload)
                }
            } catch (_: Exception) {
            }
        }
        val gen = KeyPairGenerator.getInstance("RSA")
        gen.initialize(2048)
        val kp = gen.generateKeyPair()
        val pubPayload = encodeAdbPublicKey(kp.public as RSAPublicKey)
        privFile.writeBytes(kp.private.encoded)
        pubFile.writeBytes(pubPayload)
        return AdbKeyMaterial(kp.private, pubPayload)
    }

    private fun encodeAdbPublicKey(pub: RSAPublicKey): ByteArray {
        val r32 = BigInteger.ZERO.setBit(32)
        val n = pub.modulus
        val r = BigInteger.ZERO.setBit(2048)
        val rr = r.modPow(BigInteger.valueOf(2), n)
        val rem = n.remainder(r32)
        val n0inv = r32.subtract(rem.modInverse(r32)).toInt()

        val buf = ByteBuffer.allocate(524).order(ByteOrder.LITTLE_ENDIAN)
        buf.putInt(64)
        buf.putInt(n0inv)

        var tmpN = n
        for (i in 0 until 64) {
            buf.putInt(tmpN.remainder(r32).toInt())
            tmpN = tmpN.shiftRight(32)
        }
        var tmpRR = rr
        for (i in 0 until 64) {
            buf.putInt(tmpRR.remainder(r32).toInt())
            tmpRR = tmpRR.shiftRight(32)
        }
        buf.putInt(pub.publicExponent.toInt())

        val b64 = Base64.encodeToString(buf.array(), Base64.NO_WRAP)
        return "$b64 mitvremote@android\u0000".toByteArray(Charsets.UTF_8)
    }

    private fun signToken(privateKey: PrivateKey, token: ByteArray): ByteArray {
        val input = ByteArray(SHA1_DIGEST_INFO_PREFIX.size + token.size)
        System.arraycopy(SHA1_DIGEST_INFO_PREFIX, 0, input, 0, SHA1_DIGEST_INFO_PREFIX.size)
        System.arraycopy(token, 0, input, SHA1_DIGEST_INFO_PREFIX.size, token.size)
        val cipher = Cipher.getInstance("RSA/ECB/PKCS1Padding")
        cipher.init(Cipher.ENCRYPT_MODE, privateKey)
        return cipher.doFinal(input)
    }

    private data class AdbPacket(
        val cmd: Int,
        val arg0: Int,
        val arg1: Int,
        val data: ByteArray,
    )

    private fun writePacket(out: java.io.OutputStream, cmd: Int, arg0: Int, arg1: Int, data: ByteArray) {
        var checksum = 0
        for (b in data) checksum += (b.toInt() and 0xFF)
        val hdr = ByteBuffer.allocate(24).order(ByteOrder.LITTLE_ENDIAN)
        hdr.putInt(cmd)
        hdr.putInt(arg0)
        hdr.putInt(arg1)
        hdr.putInt(data.size)
        hdr.putInt(checksum)
        hdr.putInt(cmd xor -1)
        out.write(hdr.array())
        if (data.isNotEmpty()) out.write(data)
        out.flush()
    }

    private fun readPacket(input: DataInputStream): AdbPacket {
        val hdrBytes = ByteArray(24)
        input.readFully(hdrBytes)
        val hdr = ByteBuffer.wrap(hdrBytes).order(ByteOrder.LITTLE_ENDIAN)
        val cmd = hdr.int
        val arg0 = hdr.int
        val arg1 = hdr.int
        val len = hdr.int
        hdr.int // checksum
        hdr.int // magic
        val data = if (len > 0 && len <= 1024 * 1024) {
            ByteArray(len).also { input.readFully(it) }
        } else {
            ByteArray(0)
        }
        return AdbPacket(cmd, arg0, arg1, data)
    }

    private fun openAuthenticatedAdbSocket(host: String, authWaitMs: Int): Triple<Socket, DataInputStream, java.io.OutputStream>? {
        val socket = Socket()
        return try {
            val keys = getOrCreateAdbKey()
            socket.tcpNoDelay = true
            socket.connect(InetSocketAddress(host, ADB_PORT), 2200)
            socket.soTimeout = authWaitMs
            val input = DataInputStream(socket.getInputStream())
            val output = socket.getOutputStream()

            writePacket(
                output,
                A_CNXN,
                ADB_VERSION,
                ADB_MAXDATA,
                "host::mitvremote\u0000".toByteArray(Charsets.UTF_8),
            )

            var sentSignature = false
            var sentPubKey = false
            var connected = false
            while (!connected) {
                val pkt = readPacket(input)
                when (pkt.cmd) {
                    A_CNXN -> connected = true
                    A_AUTH -> {
                        if (pkt.arg0 == AUTH_TOKEN) {
                            if (!sentSignature) {
                                sentSignature = true
                                val sig = signToken(keys.privateKey, pkt.data)
                                writePacket(output, A_AUTH, AUTH_SIGNATURE, 0, sig)
                            } else if (!sentPubKey) {
                                sentPubKey = true
                                writePacket(output, A_AUTH, AUTH_RSAPUBLICKEY, 0, keys.publicKeyPayload)
                            } else {
                                socket.close()
                                return null
                            }
                        }
                    }
                    else -> {
                        socket.close()
                        return null
                    }
                }
            }
            Triple(socket, input, output)
        } catch (_: Exception) {
            try {
                socket.close()
            } catch (_: Exception) {
            }
            null
        }
    }

    private fun pushFileViaAdbSync(host: String, localFile: File, remotePath: String): Boolean {
        val conn = openAuthenticatedAdbSocket(host, authWaitMs = 4500) ?: return false
        val (socket, input, output) = conn
        return try {
            socket.soTimeout = 15000
            val localId = 2
            writePacket(output, A_OPEN, localId, 0, "sync:\u0000".toByteArray(Charsets.UTF_8))

            var remoteId = 0
            while (remoteId == 0) {
                val pkt = readPacket(input)
                if (pkt.cmd == A_OKAY) {
                    remoteId = pkt.arg0
                } else if (pkt.cmd == A_CLSE) {
                    return false
                }
            }

            fun writeSyncAndWaitAck(payload: ByteArray): Boolean {
                writePacket(output, A_WRTE, localId, remoteId, payload)
                while (true) {
                    val pkt = readPacket(input)
                    when (pkt.cmd) {
                        A_OKAY -> return true
                        A_CLSE -> return false
                    }
                }
            }

            // SEND header: "SEND" + LE length + "<remotePath>,33188" (0100644)
            val pathSpec = "$remotePath,33188".toByteArray(Charsets.UTF_8)
            val sendHdr = ByteBuffer.allocate(8 + pathSpec.size).order(ByteOrder.LITTLE_ENDIAN)
            sendHdr.put("SEND".toByteArray(Charsets.US_ASCII))
            sendHdr.putInt(pathSpec.size)
            sendHdr.put(pathSpec)
            if (!writeSyncAndWaitAck(sendHdr.array())) return false

            // Stream DATA frames (3800 bytes each -> safely below 4096 ADB_MAXDATA)
            val chunkBuf = ByteArray(3800)
            FileInputStream(localFile).use { fis ->
                while (true) {
                    val n = fis.read(chunkBuf)
                    if (n <= 0) break
                    val frame = ByteBuffer.allocate(8 + n).order(ByteOrder.LITTLE_ENDIAN)
                    frame.put("DATA".toByteArray(Charsets.US_ASCII))
                    frame.putInt(n)
                    frame.put(chunkBuf, 0, n)
                    if (!writeSyncAndWaitAck(frame.array())) return false
                }
            }

            // DONE + mtime
            val mtime = (System.currentTimeMillis() / 1000L).toInt()
            val doneFrame = ByteBuffer.allocate(8).order(ByteOrder.LITTLE_ENDIAN)
            doneFrame.put("DONE".toByteArray(Charsets.US_ASCII))
            doneFrame.putInt(mtime)
            if (!writeSyncAndWaitAck(doneFrame.array())) return false

            // Wait for sync status response ("OKAY" or "FAIL")
            var ok = false
            while (true) {
                val pkt = readPacket(input)
                if (pkt.cmd == A_WRTE) {
                    writePacket(output, A_OKAY, localId, remoteId, ByteArray(0))
                    val statusStr = String(pkt.data, 0, minOf(4, pkt.data.size), Charsets.US_ASCII)
                    ok = statusStr == "OKAY"
                    break
                } else if (pkt.cmd == A_CLSE) {
                    break
                }
            }
            writePacket(output, A_CLSE, localId, remoteId, ByteArray(0))
            ok
        } catch (_: Exception) {
            false
        } finally {
            try {
                socket.close()
            } catch (_: Exception) {
            }
        }
    }

    // Native ADB `reboot:<target>` service (same wire path as `adb reboot` / `adb reboot -p`).
    private fun runAdbRebootService(host: String, target: String): Boolean {
        val conn = openAuthenticatedAdbSocket(host, authWaitMs = 4500) ?: return false
        val (socket, input, output) = conn
        try {
            socket.soTimeout = 4000
            val localId = 3
            val service = "reboot:$target\u0000".toByteArray(Charsets.UTF_8)
            writePacket(output, A_OPEN, localId, 0, service)
            while (true) {
                val pkt = readPacket(input)
                when (pkt.cmd) {
                    A_OKAY -> return true
                    A_WRTE -> {
                        val msg = String(pkt.data, Charsets.UTF_8).lowercase()
                        if (msg.contains("error") || msg.contains("failed") || msg.contains("denied")) {
                            return false
                        }
                    }
                    A_CLSE -> return false
                }
            }
        } catch (_: Exception) {
            return false
        } finally {
            try {
                socket.close()
            } catch (_: Exception) {
            }
        }
    }

    private fun runPowerShellFallback(host: String, cmd: String): Boolean {
        val out = runAdbShell(host, "$cmd 2>&1", authWaitMs = 4500, shellTimeoutMs = 4000) ?: return false
        val lower = out.lowercase()
        return !lower.contains("exception") &&
            !lower.contains("permission") &&
            !lower.contains("denied") &&
            !lower.contains("not found") &&
            !lower.contains("failed")
    }

    private fun runAdbShell(host: String, command: String, authWaitMs: Int, shellTimeoutMs: Int = 5000): String? {
        val conn = openAuthenticatedAdbSocket(host, authWaitMs) ?: return null
        val (socket, input, output) = conn
        return try {
            socket.soTimeout = shellTimeoutMs
            val localId = 1
            val openPayload = "shell:$command\u0000".toByteArray(Charsets.UTF_8)
            writePacket(output, A_OPEN, localId, 0, openPayload)

            var remoteId = 0
            val outBuf = ByteArrayOutputStream()
            while (true) {
                val pkt = readPacket(input)
                when (pkt.cmd) {
                    A_OKAY -> remoteId = pkt.arg0
                    A_WRTE -> {
                        if (remoteId == 0) remoteId = pkt.arg0
                        outBuf.write(pkt.data)
                        writePacket(output, A_OKAY, localId, remoteId, ByteArray(0))
                    }
                    A_CLSE -> break
                }
            }
            outBuf.toString("UTF-8")
        } catch (_: Exception) {
            null
        } finally {
            try {
                socket.close()
            } catch (_: Exception) {
            }
        }
    }

    private fun parseDfAvailMb(dfValue: String?): Int? {
        if (dfValue.isNullOrBlank()) return null
        val parts = dfValue.trim().split(Regex("\\s+"))
        if (parts.size < 4) return null
        val availKb = parts[3].toLongOrNull() ?: return null
        return (availKb / 1024L).toInt()
    }

    private fun parseRamAvailMb(ramLine: String?): Int? {
        if (ramLine.isNullOrBlank()) return null
        val match = Regex("(\\d+)").find(ramLine) ?: return null
        val kb = match.groupValues[1].toLongOrNull() ?: return null
        return (kb / 1024L).toInt()
    }

    private fun parseTvStatus(raw: String?): Map<String, Any?>? {
        if (raw.isNullOrBlank()) return null
        val kv = mutableMapOf<String, String>()
        for (line in raw.lines()) {
            val idx = line.indexOf('=')
            if (idx > 0) {
                kv[line.substring(0, idx).trim()] = line.substring(idx + 1).trim()
            }
        }
        val bl = kv["BL"]?.toIntOrNull()?.coerceIn(0, 100)
        val blue = kv["BLUE"]?.toIntOrNull() == 1
        val pictureOff = kv["POFF"]?.toIntOrNull() == 0
        val ss = kv["SS"]?.toIntOrNull()
        val storageMb = parseDfAvailMb(kv["DF"])
        val ramMb = parseRamAvailMb(kv["RAM"])
        if (bl == null && storageMb == null && ramMb == null) return null
        return mapOf(
            "backlight" to bl,
            "blueLight" to blue,
            "pictureOff" to pictureOff,
            "soundStyle" to ss,
            "freeStorageMb" to storageMb,
            "freeRamMb" to ramMb,
        )
    }

    private fun parseBoostResult(raw: String?): Map<String, Any?>? {
        if (raw == null || !raw.contains("BOOST_OK")) return null
        val kv = mutableMapOf<String, String>()
        for (line in raw.lines()) {
            val idx = line.indexOf('=')
            if (idx > 0) {
                kv[line.substring(0, idx).trim()] = line.substring(idx + 1).trim()
            }
        }
        val beforeMb = parseDfAvailMb(kv["DF1"]) ?: 0
        val afterMb = parseDfAvailMb(kv["DF2"]) ?: beforeMb
        val freedMb = (afterMb - beforeMb).coerceAtLeast(0)
        val ramMb = parseRamAvailMb(kv["RAM"])
        return mapOf(
            "freedStorageMb" to freedMb,
            "freeStorageMb" to afterMb,
            "freeRamMb" to ramMb,
        )
    }

    fun shutdown() {
        executor.shutdownNow()
    }
}
