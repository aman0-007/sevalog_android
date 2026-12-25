package tech.sai9.sevalog.data

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import androidx.core.content.edit
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.serialization.json.Json
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

interface Vault {
    fun seal(plain: ByteArray): ByteArray
    fun open(sealed: ByteArray): ByteArray
}

/** Encrypts with a key that never leaves the phone's secure hardware. */
class KeystoreVault : Vault {
    override fun seal(plain: ByteArray): ByteArray {
        val cipher = Cipher.getInstance(TRANSFORMATION).apply { init(Cipher.ENCRYPT_MODE, key()) }
        return cipher.iv + cipher.doFinal(plain)
    }

    override fun open(sealed: ByteArray): ByteArray {
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(TAG_BITS, sealed, 0, IV_BYTES))
        return cipher.doFinal(sealed, IV_BYTES, sealed.size - IV_BYTES)
    }

    private fun key(): SecretKey {
        val store = KeyStore.getInstance(PROVIDER).apply { load(null) }
        (store.getKey(ALIAS, null) as? SecretKey)?.let { return it }
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, PROVIDER).run {
            init(
                KeyGenParameterSpec.Builder(ALIAS, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                    .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                    .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                    .build(),
            )
            generateKey()
        }
    }

    private companion object {
        const val PROVIDER = "AndroidKeyStore"
        const val ALIAS = "session"
        const val TRANSFORMATION = "AES/GCM/NoPadding"
        const val IV_BYTES = 12
        const val TAG_BITS = 128
    }
}

/** Who is signed in. */
class SessionStore(context: Context, private val vault: Vault = KeystoreVault()) {
    private val prefs = context.getSharedPreferences("session", Context.MODE_PRIVATE)
    private val current = MutableStateFlow(read())
    val session: StateFlow<Session?> = current.asStateFlow()

    var appLock: Boolean
        get() = prefs.getBoolean(APP_LOCK, false)
        set(value) = prefs.edit { putBoolean(APP_LOCK, value) }

    fun save(session: Session) {
        val sealed = vault.seal(Json.encodeToString(session).encodeToByteArray())
        prefs.edit { putString(SESSION, Base64.encodeToString(sealed, Base64.NO_WRAP)) }
        current.value = session
    }

    fun clear() {
        prefs.edit { clear() }
        current.value = null
    }

    // A key that was lost, for example after a reset of the phone's lock, means signing in again
    private fun read(): Session? = prefs.getString(SESSION, null)?.let { text ->
        runCatching { Json.decodeFromString<Session>(vault.open(Base64.decode(text, Base64.NO_WRAP)).decodeToString()) }.getOrNull()
    }

    private companion object {
        const val SESSION = "session"
        const val APP_LOCK = "appLock"
    }
}
