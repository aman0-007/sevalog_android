package tech.sai9.sevalog

import android.app.Application
import tech.sai9.sevalog.data.SessionStore
import tech.sai9.sevalog.data.SevaApi
import tech.sai9.sevalog.data.Updates
import java.io.File

class SevaLogApp : Application() {
    val sessions by lazy { SessionStore(this) }
    val api by lazy { SevaApi(BuildConfig.API_URL, sessions, File(cacheDir, "answers")) }
    val updates by lazy { Updates(BuildConfig.RELEASE_URL, BuildConfig.VERSION_CODE) }
}
