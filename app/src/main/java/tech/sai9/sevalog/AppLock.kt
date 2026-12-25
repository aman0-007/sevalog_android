package tech.sai9.sevalog

import android.os.SystemClock
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import tech.sai9.sevalog.data.SessionStore

/** Optional: asks for the fingerprint or the phone's PIN after the app was away for a while. */
class AppLock(private val sessions: SessionStore, private val clock: () -> Long = SystemClock::elapsedRealtime) : DefaultLifecycleObserver {
    var enabled by mutableStateOf(sessions.appLock)
        private set
    var locked by mutableStateOf(sessions.appLock)
        private set
    private var leftAt: Long? = null

    fun enable(value: Boolean) {
        sessions.appLock = value
        enabled = value
    }

    fun unlock() {
        locked = false
    }

    override fun onStop(owner: LifecycleOwner) {
        leftAt = clock()
    }

    override fun onStart(owner: LifecycleOwner) {
        // Read again: signing out turns the lock off
        enabled = sessions.appLock
        if (enabled && leftAt?.let { clock() - it > GRACE_MS } == true) locked = true
    }

    private companion object {
        const val GRACE_MS = 60_000L
    }
}
