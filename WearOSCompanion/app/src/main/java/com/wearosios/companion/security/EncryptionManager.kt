package com.wearosios.companion.security

import android.util.Log
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import org.json.JSONObject
import java.math.BigInteger
import java.security.*
import java.security.interfaces.ECPublicKey
import java.security.spec.ECGenParameterSpec
import java.security.spec.ECPoint
import java.security.spec.ECPublicKeySpec
import java.security.spec.X509EncodedKeySpec
import java.util.*
import javax.crypto.Cipher
import javax.crypto.KeyAgreement
import javax.crypto.Mac
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec

/**
 * Manages end-to-end encryption for BLE communications using ECDH key exchange and AES-256-GCM
 *
 * Uses P-256 ECDH to match iOS CryptoKit P256.KeyAgreement.
 * Uses AES-256-GCM for authenticated encryption
 */
class EncryptionManager {

    companion object {
        private const val TAG = "EncryptionManager"
        private const val KEY_ALGORITHM = "EC"
        private const val KEY_AGREEMENT_ALGORITHM = "ECDH"
        private const val CURVE_NAME = "secp256r1"
        private const val CIPHER_ALGORITHM = "AES/GCM/NoPadding"
        private const val KEY_SIZE = 256 // bits
        private const val GCM_TAG_LENGTH = 128 // bits
        private const val GCM_IV_LENGTH = 12 // bytes (96 bits recommended for GCM)
        private const val P256_RAW_PUBLIC_KEY_LENGTH = 65
        private val HKDF_SALT = "WearOS_iOS_Bridge_Salt".toByteArray(Charsets.UTF_8)
        private val HKDF_INFO = "Handshake_Session".toByteArray(Charsets.UTF_8)

        val instance = EncryptionManager()
    }

    // State flows
    private val _isKeyExchangeComplete = MutableStateFlow(false)
    val isKeyExchangeComplete: StateFlow<Boolean> = _isKeyExchangeComplete.asStateFlow()

    private val _encryptionEnabled = MutableStateFlow(false)
    val encryptionEnabled: StateFlow<Boolean> = _encryptionEnabled.asStateFlow()

    // Key management
    private var keyPair: KeyPair? = null
    private var sharedSecret: ByteArray? = null
    private var peerPublicKey: PublicKey? = null

    // Session management
    private var sessionId: String? = null
    private var keyExchangeTimestamp: Long? = null

    init {
        generateKeyPair()
    }

    // MARK: - Key Generation

    /**
     * Generate a new P-256 key pair for ECDH
     */
    fun generateKeyPair() {
        try {
            val keyPairGenerator = KeyPairGenerator.getInstance(KEY_ALGORITHM)
            keyPairGenerator.initialize(ECGenParameterSpec(CURVE_NAME), SecureRandom())
            keyPair = keyPairGenerator.generateKeyPair()
            Log.d(TAG, "🔐 Generated new P-256 key pair")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to generate key pair", e)
        }
    }

    /**
     * Get our public key for sharing with peer
     */
    val publicKeyData: ByteArray?
        get() = (keyPair?.public as? ECPublicKey)?.let { encodeRawP256PublicKey(it) }

    // MARK: - Key Exchange

    /**
     * Perform ECDH key exchange with peer's public key
     *
     * @param peerPublicKeyData The peer's public key raw data
     * @return Success status
     */
    fun performKeyExchange(peerPublicKeyData: ByteArray): Boolean {
        return try {
            val localKeyPair = keyPair ?: run {
                Log.e(TAG, "Key pair not generated")
                return false
            }

            // Parse peer's raw P-256 public key.
            peerPublicKey = decodePeerPublicKey(peerPublicKeyData)

            // Perform ECDH
            val keyAgreement = KeyAgreement.getInstance(KEY_AGREEMENT_ALGORITHM)
            keyAgreement.init(localKeyPair.private)
            keyAgreement.doPhase(peerPublicKey, true)

            val rawSharedSecret = keyAgreement.generateSecret()

            // Derive the same AES-256 key as iOS CryptoKit.
            sharedSecret = hkdfSha256(rawSharedSecret, HKDF_SALT, HKDF_INFO, KEY_SIZE / 8)

            // Mark key exchange as complete
            _isKeyExchangeComplete.value = true
            _encryptionEnabled.value = true
            keyExchangeTimestamp = System.currentTimeMillis()
            sessionId = UUID.randomUUID().toString()

            Log.d(TAG, "🔐 Key exchange completed successfully")
            Log.d(TAG, "🔐 Session ID: $sessionId")

            true
        } catch (e: Exception) {
            Log.e(TAG, "Key exchange failed", e)
            false
        }
    }

    /**
     * RFC 5869 HKDF-SHA256.
     */
    private fun hkdfSha256(inputKeyMaterial: ByteArray, salt: ByteArray, info: ByteArray, outputLength: Int): ByteArray {
        val mac = Mac.getInstance("HmacSHA256")

        mac.init(SecretKeySpec(salt, "HmacSHA256"))
        val pseudoRandomKey = mac.doFinal(inputKeyMaterial)

        var previous = ByteArray(0)
        var output = ByteArray(0)
        var counter = 1

        while (output.size < outputLength) {
            mac.init(SecretKeySpec(pseudoRandomKey, "HmacSHA256"))
            mac.update(previous)
            mac.update(info)
            mac.update(counter.toByte())
            previous = mac.doFinal()
            output += previous
            counter += 1
        }

        return output.copyOf(outputLength)
    }

    // MARK: - Encryption / Decryption

    /**
     * Encrypt data using AES-256-GCM
     *
     * @param plaintext Data to encrypt
     * @return Encrypted data (IV + ciphertext + tag) or null on failure
     */
    fun encrypt(plaintext: ByteArray): ByteArray? {
        val secret = sharedSecret ?: run {
            Log.e(TAG, "No shared secret established")
            return null
        }

        if (!_encryptionEnabled.value) {
            Log.e(TAG, "Encryption not enabled")
            return null
        }

        return try {
            // Generate random IV (12 bytes for GCM)
            val iv = ByteArray(GCM_IV_LENGTH)
            SecureRandom().nextBytes(iv)

            // Initialize cipher
            val cipher = Cipher.getInstance(CIPHER_ALGORITHM)
            val keySpec = SecretKeySpec(secret, "AES")
            val gcmSpec = GCMParameterSpec(GCM_TAG_LENGTH, iv)
            cipher.init(Cipher.ENCRYPT_MODE, keySpec, gcmSpec)

            // Encrypt
            val ciphertext = cipher.doFinal(plaintext)

            // Combine IV + ciphertext + tag (tag is appended by GCM)
            val combined = ByteArray(iv.size + ciphertext.size)
            System.arraycopy(iv, 0, combined, 0, iv.size)
            System.arraycopy(ciphertext, 0, combined, iv.size, ciphertext.size)

            combined
        } catch (e: Exception) {
            Log.e(TAG, "Encryption failed", e)
            null
        }
    }

    /**
     * Decrypt data using AES-256-GCM
     *
     * @param ciphertext Encrypted data (IV + ciphertext + tag)
     * @return Decrypted plaintext or null on failure
     */
    fun decrypt(ciphertext: ByteArray): ByteArray? {
        val secret = sharedSecret ?: run {
            Log.e(TAG, "No shared secret established")
            return null
        }

        if (!_encryptionEnabled.value) {
            Log.e(TAG, "Encryption not enabled")
            return null
        }

        if (ciphertext.size < GCM_IV_LENGTH) {
            Log.e(TAG, "Ciphertext too short")
            return null
        }

        return try {
            // Extract IV and ciphertext
            val iv = ByteArray(GCM_IV_LENGTH)
            System.arraycopy(ciphertext, 0, iv, 0, GCM_IV_LENGTH)

            val encryptedData = ByteArray(ciphertext.size - GCM_IV_LENGTH)
            System.arraycopy(ciphertext, GCM_IV_LENGTH, encryptedData, 0, encryptedData.size)

            // Initialize cipher
            val cipher = Cipher.getInstance(CIPHER_ALGORITHM)
            val keySpec = SecretKeySpec(secret, "AES")
            val gcmSpec = GCMParameterSpec(GCM_TAG_LENGTH, iv)
            cipher.init(Cipher.DECRYPT_MODE, keySpec, gcmSpec)

            // Decrypt (GCM will automatically verify the tag)
            cipher.doFinal(encryptedData)
        } catch (e: Exception) {
            Log.e(TAG, "Decryption failed", e)
            null
        }
    }

    // MARK: - Session Management

    /**
     * Reset encryption session (call when disconnecting or re-pairing)
     */
    fun resetSession() {
        sharedSecret = null
        peerPublicKey = null
        _isKeyExchangeComplete.value = false
        _encryptionEnabled.value = false
        sessionId = null
        keyExchangeTimestamp = null

        // Generate new key pair for next session
        generateKeyPair()

        Log.d(TAG, "🔐 Encryption session reset")
    }

    /**
     * Check if session is still valid
     */
    fun isSessionValid(): Boolean {
        return sharedSecret != null && _isKeyExchangeComplete.value
    }

    // MARK: - Security Features

    /**
     * Generate authentication tag for message integrity
     */
    fun generateAuthTag(data: ByteArray): ByteArray {
        val messageDigest = MessageDigest.getInstance("SHA-256")
        messageDigest.update(data)
        sharedSecret?.let { messageDigest.update(it) }
        return messageDigest.digest()
    }

    /**
     * Verify authentication tag
     */
    fun verifyAuthTag(tag: ByteArray, data: ByteArray): Boolean {
        val computedTag = generateAuthTag(data)
        return computedTag.contentEquals(tag)
    }

    // MARK: - Key Exchange Message

    /**
     * Create a key exchange message with our raw P-256 public key.
     * iOS CryptoKit expects the uncompressed 65-byte SEC1 representation.
     */
    fun createKeyExchangeMessage(): ByteArray? {
        return publicKeyData
    }

    /**
     * Parse key exchange message from peer.
     * Current protocol is raw P-256; JSON is accepted only for older dev builds.
     */
    fun parseKeyExchangeMessage(data: ByteArray): ByteArray? {
        if (isRawP256PublicKey(data)) {
            return data
        }

        return try {
            val json = JSONObject(String(data))
            val publicKeyStr = json.getString("publicKey")
            Base64.getDecoder().decode(publicKeyStr)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to parse key exchange message", e)
            null
        }
    }

    private fun isRawP256PublicKey(data: ByteArray): Boolean {
        return data.size == P256_RAW_PUBLIC_KEY_LENGTH && data[0] == 0x04.toByte()
    }

    private fun decodePeerPublicKey(data: ByteArray): PublicKey {
        if (!isRawP256PublicKey(data)) {
            return KeyFactory.getInstance(KEY_ALGORITHM).generatePublic(X509EncodedKeySpec(data))
        }

        val localParams = (keyPair?.public as? ECPublicKey)?.params
            ?: throw IllegalStateException("Local P-256 key pair not available")
        val x = BigInteger(1, data.copyOfRange(1, 33))
        val y = BigInteger(1, data.copyOfRange(33, 65))
        val keySpec = ECPublicKeySpec(ECPoint(x, y), localParams)
        return KeyFactory.getInstance(KEY_ALGORITHM).generatePublic(keySpec)
    }

    private fun encodeRawP256PublicKey(publicKey: ECPublicKey): ByteArray {
        val x = fixedLength(publicKey.w.affineX.toByteArray(), 32)
        val y = fixedLength(publicKey.w.affineY.toByteArray(), 32)
        return byteArrayOf(0x04) + x + y
    }

    private fun fixedLength(source: ByteArray, length: Int): ByteArray {
        val withoutSignByte = if (source.size > length && source[0] == 0.toByte()) {
            source.copyOfRange(source.size - length, source.size)
        } else {
            source
        }

        if (withoutSignByte.size == length) {
            return withoutSignByte
        }

        val output = ByteArray(length)
        val copyStart = maxOf(0, withoutSignByte.size - length)
        val copyLength = minOf(withoutSignByte.size, length)
        System.arraycopy(withoutSignByte, copyStart, output, length - copyLength, copyLength)
        return output
    }
}
