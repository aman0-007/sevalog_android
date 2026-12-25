package tech.sai9.sevalog

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.joinAll
import kotlinx.coroutines.launch
import kotlinx.coroutines.runBlocking
import mockwebserver3.MockResponse
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import tech.sai9.sevalog.data.ApiException
import tech.sai9.sevalog.data.QrCode
import tech.sai9.sevalog.data.Updates

@RunWith(RobolectricTestRunner::class)
class ApiTest {
    @get:Rule val folder = TemporaryFolder()
    private val server = FakeServer()
    private val sessions = sessionStore()
    private val api by lazy { apiFor(server, sessions, folder.root.resolve("cache")) }

    @After fun close() = server.close()

    private fun loginAs(role: String) = FakeServer.ok(
        """{"token":"t2","user":{"userId":"$ME","firstName":"Asha","lastName":"Rao","email":"asha@example.org","role":"$role","adminLevel":null,"emailVerified":true}}""",
    )

    private fun failure(action: suspend () -> Unit) = assertThrows(ApiException::class.java) { runBlocking { action() } }

    @Test
    fun `signing in keeps the session, encrypted, and sends it along`() = runBlocking {
        server.answers["POST /auth/login"] = loginAs("volunteer")
        api.signIn(" asha@example.org ", "secret pass")
        assertEquals("""{"email":"asha@example.org","password":"secret pass"}""", server.sent("POST /auth/login").single().body?.utf8())
        api.events()
        assertEquals("Bearer t2", server.sent("GET /volunteer/events").single().headers["Authorization"])
        assertEquals("t2", sessionStore().session.value?.token)
    }

    @Test
    fun `admins are sent to the website`() {
        server.answers["POST /auth/login"] = loginAs("admin")
        assertTrue(failure { api.signIn("a@b.c", "x") }.message!!.contains("website"))
        assertNull(sessions.session.value)
    }

    @Test
    fun `a wrong password shows the server's message`() {
        server.answers["POST /auth/login"] = FakeServer.error(401, "Invalid email or password.", "INVALID_CREDENTIALS")
        assertEquals("Invalid email or password.", failure { api.signIn("a@b.c", "x") }.message)
    }

    @Test
    fun `an ended session signs out and forgets the saved lists`() {
        sessions.save(session)
        runBlocking { api.events() }
        server.answers["GET /volunteer/tasks"] = FakeServer.error(401, "Token expired", "TOKEN_EXPIRED")
        assertEquals("SESSION_ENDED", failure { api.tasks() }.code)
        assertNull(sessions.session.value)
        assertFalse(folder.root.resolve("cache").exists())
    }

    @Test
    fun `signing out while lists are loading leaves nothing on the phone`() = runBlocking {
        repeat(100) {
            sessions.save(session)
            val loading = List(4) { launch(Dispatchers.IO) { runCatching { api.events(); api.dashboard() } } }
            launch(Dispatchers.IO) { api.signOut() }.join()
            loading.joinAll()
            assertFalse(folder.root.resolve("cache").exists())
        }
    }

    @Test
    fun `without a connection the last answer is shown`() = runBlocking {
        sessions.save(session)
        server.answers["GET /volunteer/events"] = FakeServer.ok("[${eventJson("e1", "Drive", 600)}]")
        assertFalse(api.events().saved)
        server.close()
        val again = api.events()
        assertTrue(again.saved)
        assertEquals("Drive", again.value.single().title)
        assertTrue(failure { api.tasks() }.message!!.contains("No connection"))
    }

    @Test
    fun `numbers may arrive as text`() = runBlocking {
        sessions.save(session)
        assertEquals(12.5, api.dashboard().value.impact.hours, 0.0)
    }

    @Test
    fun `a scan goes to the address for its kind`() = runBlocking {
        sessions.save(session)
        server.answers["POST /volunteer/events/check-out"] = FakeServer.ok("""{"attendance_id":"a","event_id":"e1","status":"present","hours_logged":"3.00"}""")
        val code = QrCode.parse(qr("checkout"))!!
        assertEquals(3.0, api.scan(code).hours!!, 0.0)
        assertEquals("""{"token":"${code.token}"}""", server.sent("POST /volunteer/events/check-out").single().body?.utf8())
    }

    @Test
    fun `web pages instead of answers give a readable message`() {
        sessions.save(session)
        for (page in listOf(MockResponse(code = 502, body = "<html>Bad gateway"), MockResponse(code = 200, body = "<html>Hotel wifi"))) {
            server.answers["GET /volunteer/tasks"] = page
            assertTrue(failure { api.tasks() }.message!!.contains("not available right now"))
        }
    }

    @Test
    fun `only a newer version is offered`() = runBlocking {
        server.answers["GET /version.json"] = MockResponse(body = """{"versionCode":10200,"versionName":"1.2.0"}""")
        assertEquals("1.2.0", Updates(server.url, 10100).newer()?.versionName)
        assertNull(Updates(server.url, 10200).newer())
        server.answers["GET /version.json"] = MockResponse(code = 404)
        assertNull(Updates(server.url, 1).newer())
    }
}
