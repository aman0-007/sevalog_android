package tech.sai9.sevalog

import androidx.lifecycle.testing.TestLifecycleOwner
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner

@RunWith(RobolectricTestRunner::class)
class AppLockTest {
    @Test
    fun `locks at the start and after more than a minute away`() {
        val sessions = sessionStore()
        assertEquals(false, AppLock(sessions).locked)
        sessions.appLock = true
        var time = 0L
        val lock = AppLock(sessions) { time }
        val owner = TestLifecycleOwner()
        assertEquals(true, lock.locked)
        lock.unlock()
        lock.onStop(owner); time += 30_000; lock.onStart(owner)
        assertEquals(false, lock.locked)
        lock.onStop(owner); time += 61_000; lock.onStart(owner)
        assertEquals(true, lock.locked)
    }
}
