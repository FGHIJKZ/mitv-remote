package com.mitvremote.tv

import android.content.Context
import org.bouncycastle.asn1.x500.X500Name
import org.bouncycastle.cert.jcajce.JcaX509CertificateConverter
import org.bouncycastle.cert.jcajce.JcaX509v3CertificateBuilder
import org.bouncycastle.jce.provider.BouncyCastleProvider
import org.bouncycastle.operator.jcajce.JcaContentSignerBuilder
import java.io.File
import java.math.BigInteger
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.SecureRandom
import java.security.Security
import java.security.cert.X509Certificate
import java.security.interfaces.RSAPublicKey
import java.util.Date
import javax.net.ssl.KeyManagerFactory
import javax.net.ssl.SSLContext
import javax.net.ssl.SSLSocketFactory
import javax.net.ssl.X509TrustManager

class TlsCertManager(private val context: Context) {
    private val storeFile = File(context.filesDir, "atv_client_identity.p12")
    private val storePassword = "atv_remote_local_keystore".toCharArray()
    private val keyAlias = "atv_remote_client"

    init {
        if (Security.getProvider(BouncyCastleProvider.PROVIDER_NAME) == null) {
            Security.addProvider(BouncyCastleProvider())
        }
    }

    @Synchronized
    private fun loadOrCreateKeyStore(): KeyStore {
        val ks = KeyStore.getInstance("PKCS12")
        if (storeFile.exists()) {
            try {
                storeFile.inputStream().use { ks.load(it, storePassword) }
                if (ks.containsAlias(keyAlias)) {
                    return ks
                }
            } catch (_: Exception) {
                // Regenerate corrupted keystore
            }
        }

        val keyGen = KeyPairGenerator.getInstance("RSA")
        keyGen.initialize(2048, SecureRandom())
        val keyPair = keyGen.generateKeyPair()

        val now = System.currentTimeMillis()
        val notBefore = Date(now - 86_400_000L)
        val notAfter = Date(now + 20L * 365 * 86_400_000L)
        val dn = X500Name("CN=Poco F5 TV Remote, O=MiTVRemote")
        val serial = BigInteger(64, SecureRandom()).abs()

        val builder = JcaX509v3CertificateBuilder(
            dn,
            serial,
            notBefore,
            notAfter,
            dn,
            keyPair.public
        )
        val signer = JcaContentSignerBuilder("SHA256withRSA")
            .build(keyPair.private)
        val cert = JcaX509CertificateConverter()
            .getCertificate(builder.build(signer))

        ks.load(null, null)
        ks.setKeyEntry(keyAlias, keyPair.private, storePassword, arrayOf(cert))
        storeFile.outputStream().use { ks.store(it, storePassword) }
        return ks
    }

    fun getClientModulusAndExponent(): Pair<ByteArray, ByteArray> {
        val ks = loadOrCreateKeyStore()
        val cert = ks.getCertificate(keyAlias) as X509Certificate
        val pub = cert.publicKey as RSAPublicKey
        return Pair(pub.modulus.toByteArray(), pub.publicExponent.toByteArray())
    }

    fun createSocketFactory(): SSLSocketFactory {
        val ks = loadOrCreateKeyStore()
        val kmf = KeyManagerFactory.getInstance(KeyManagerFactory.getDefaultAlgorithm())
        kmf.init(ks, storePassword)

        val trustAll = object : X509TrustManager {
            override fun checkClientTrusted(chain: Array<out X509Certificate>?, authType: String?) {}
            override fun checkServerTrusted(chain: Array<out X509Certificate>?, authType: String?) {}
            override fun getAcceptedIssuers(): Array<X509Certificate> = emptyArray()
        }

        val ctx = SSLContext.getInstance("TLS")
        ctx.init(kmf.keyManagers, arrayOf(trustAll), SecureRandom())
        return ctx.socketFactory
    }
}

