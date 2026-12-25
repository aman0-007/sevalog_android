package tech.sai9.sevalog.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import okhttp3.OkHttpClient
import okhttp3.Request

/** An app from a website does not update itself, so it looks for a newer version. */
class Updates(private val releaseUrl: String, private val versionCode: Int, private val client: OkHttpClient = OkHttpClient()) {
    @Serializable
    data class Release(val versionCode: Int, val versionName: String)

    val downloadUrl = "$releaseUrl/SevaLog.apk"

    /** Null when this is the newest version or when the check did not work. */
    suspend fun newer(): Release? = withContext(Dispatchers.IO) {
        runCatching {
            client.newCall(Request.Builder().url("$releaseUrl/version.json").build()).execute().use { answer ->
                if (answer.isSuccessful) Json.decodeFromString<Release>(answer.body.string()) else null
            }
        }.getOrNull()?.takeIf { it.versionCode > versionCode }
    }
}
