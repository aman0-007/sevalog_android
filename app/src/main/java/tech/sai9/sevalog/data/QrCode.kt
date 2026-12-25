package tech.sai9.sevalog.data

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import java.util.Base64

/**
 * The QR code on the coordinator's screen is a signed token. Its content says whether
 * it is for check-in or check-out, so one scan button is enough. The server checks the
 * signature and the age of the code; here it is only sorted.
 */
data class QrCode(val token: String, val action: Action) {
    enum class Action(val path: String) { CheckIn("check-in"), CheckOut("check-out") }

    @Serializable
    private data class Claims(val eventId: String, val action: String)

    companion object {
        private val json = Json { ignoreUnknownKeys = true }

        /** Null when it is some other QR code. */
        fun parse(text: String): QrCode? {
            val token = text.trim()
            val payload = token.split('.').takeIf { it.size == 3 }?.get(1) ?: return null
            val claims = runCatching {
                json.decodeFromString<Claims>(Base64.getUrlDecoder().decode(payload).decodeToString())
            }.getOrNull() ?: return null
            val action = when (claims.action) {
                "checkin" -> Action.CheckIn
                "checkout" -> Action.CheckOut
                else -> return null
            }
            return QrCode(token, action)
        }
    }
}
