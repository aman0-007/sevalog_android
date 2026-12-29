package tech.sai9.sevalog.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.NonCancellable
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.decodeFromJsonElement
import kotlinx.serialization.json.encodeToJsonElement
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import java.io.File
import java.io.IOException
import java.util.concurrent.TimeUnit

/** A problem with a message that can be shown as it is. */
class ApiException(message: String, val code: String? = null) : Exception(message)

/** `saved` means that there was no connection and this is the last known answer. */
data class Fetched<T>(val value: T, val saved: Boolean = false)

/** The only place that talks to the SevaLog API. */
class SevaApi(
    private val baseUrl: String,
    private val sessions: SessionStore,
    private val cache: File,
    private val client: OkHttpClient = OkHttpClient.Builder().callTimeout(25, TimeUnit.SECONDS).build(),
) {
    @Serializable
    private data class Envelope(val message: String? = null, val code: String? = null, val data: JsonElement = JsonNull)

    @Serializable
    private data class Credentials(val email: String, val password: String)

    @Serializable
    private data class Email(val email: String)

    @Serializable
    private data class Scan(val token: String)

    @Serializable
    private data class Progress(val status: String, @SerialName("volunteer_remarks") val remarks: String)

    private val cacheLock = Mutex()

    val session get() = sessions.session

    suspend fun signIn(email: String, password: String) {
        val answer = send("POST", "/auth/login", json.encodeToJsonElement(Credentials(email.trim(), password)), signedIn = false)
        val session = json.decodeFromJsonElement<Session>(answer.data)
        if (session.user.role != "volunteer") throw ApiException("This app is for volunteers. Admins please use the website.")
        changeSession { sessions.save(session) }
    }

    suspend fun signOut() = changeSession { sessions.clear() }

    /** The saved lists belong to one person. They go first, and leaving the screen does not stop this. */
    private suspend fun changeSession(change: () -> Unit) = withContext(NonCancellable + Dispatchers.IO) {
        cacheLock.withLock {
            cache.deleteRecursively()
            change()
        }
    }

    suspend fun requestPasswordReset(email: String): String =
        send("POST", "/auth/forgot-password", json.encodeToJsonElement(Email(email.trim())), signedIn = false).message.orEmpty()

    suspend fun resendVerification(): String = send("POST", "/auth/resend-verification").message.orEmpty()

    /** Picks up a changed name or a confirmed email address. */
    suspend fun refreshUser() {
        val before = sessions.session.value ?: return
        val user = json.decodeFromJsonElement<User>(send("GET", "/auth/me").data)
        if (sessions.session.value?.token == before.token && user != before.user) sessions.save(before.copy(user = user))
    }

    suspend fun dashboard(): Fetched<Dashboard> = fetch("/volunteer/dashboard")
    suspend fun events(): Fetched<List<Event>> = fetch("/volunteer/events")
    suspend fun tasks(): Fetched<List<Task>> = fetch("/volunteer/tasks")
    suspend fun certificates(): Fetched<List<Certificate>> = fetch("/volunteer/certificates")

    suspend fun feed(): Fetched<List<FeedPost>> = fetch("/volunteer/feed?limit=15")
    suspend fun leaderboard(board: Board): Fetched<List<Ranking>> = fetch("/volunteer/leaderboard?type=${board.type}")

    suspend fun register(eventId: String): String = send("POST", "/volunteer/events/$eventId/register").message.orEmpty()
    suspend fun withdraw(eventId: String): String = send("POST", "/volunteer/events/$eventId/withdraw").message.orEmpty()

    suspend fun scan(code: QrCode): Attendance =
        json.decodeFromJsonElement(send("POST", "/volunteer/events/${code.action.path}", json.encodeToJsonElement(Scan(code.token))).data)

    suspend fun updateTask(taskId: String, status: String, remarks: String): String =
        send("PATCH", "/volunteer/tasks/$taskId/progress", json.encodeToJsonElement(Progress(status, remarks))).message.orEmpty()

    /** Without a connection the last answer is shown, for example at an event with bad reception. */
    private suspend inline fun <reified T> fetch(path: String): Fetched<T> {
        val token = sessions.session.value?.token
        val file = File(cache, path.trim('/').replace(Regex("[^a-z0-9]"), "-") + ".json")
        return try {
            val data = send("GET", path).data
            val value = json.decodeFromJsonElement<T>(data)
            withContext(Dispatchers.IO) {
                cacheLock.withLock {
                    // Not when nobody is signed in, or somebody signed out in the meantime
                    if (token != null && sessions.session.value?.token == token) {
                        // A full phone must not stop the app from showing the answer
                        runCatching {
                            cache.mkdirs()
                            file.writeText(data.toString())
                        }
                    }
                }
            }
            Fetched(value)
        } catch (e: OfflineException) {
            withContext(Dispatchers.IO) { runCatching { Fetched(json.decodeFromString<T>(file.readText()), saved = true) }.getOrNull() }
                ?: throw ApiException(e.message.orEmpty())
        }
    }

    private class OfflineException : IOException("No connection to SevaLog. Please check your internet and try again.")

    private suspend fun send(method: String, path: String, body: JsonElement? = null, signedIn: Boolean = true): Envelope =
        withContext(Dispatchers.IO) {
            val token = if (signedIn) sessions.session.value?.token else null
            val content = (body?.toString() ?: "").toRequestBody(JSON_TYPE).takeIf { method != "GET" }
            val request = Request.Builder().url(baseUrl + path).method(method, content)
                .apply { if (token != null) header("Authorization", "Bearer $token") }
                .build()
            val (status, text) = try {
                client.newCall(request).execute().use { it.code to it.body.string() }
            } catch (_: IOException) {
                throw OfflineException()
            }
            // A proxy or a hotel wifi may answer with a web page
            val envelope = runCatching { json.decodeFromString<Envelope>(text) }.getOrNull()
            if (status == 401 && token != null) {
                // An old answer must not end a newer session
                if (sessions.session.value?.token == token) signOut()
                throw ApiException("Your session has ended. Please sign in again.", "SESSION_ENDED")
            }
            if (status in 200..299 && envelope != null) return@withContext envelope
            if (envelope?.message != null) throw ApiException(envelope.message, envelope.code)
            throw if (status == 429) ApiException("Too many attempts. Please wait a few minutes.") else ApiException("SevaLog is not available right now. Please try again later.")
        }

    private companion object {
        val JSON_TYPE = "application/json".toMediaType()
        val json = Json {
            ignoreUnknownKeys = true
            coerceInputValues = true
        }
    }
}
