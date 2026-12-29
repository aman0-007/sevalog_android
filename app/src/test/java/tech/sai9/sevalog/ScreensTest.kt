package tech.sai9.sevalog

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.hasText
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.hasScrollToIndexAction
import androidx.compose.ui.test.isDialog
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onLast
import androidx.compose.ui.test.performScrollToIndex
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import androidx.compose.ui.test.onRoot
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.dp
import com.github.takahirom.roborazzi.captureRoboImage
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import tech.sai9.sevalog.data.Impact
import tech.sai9.sevalog.data.QrCode
import tech.sai9.sevalog.data.Updates
import tech.sai9.sevalog.ui.ImpactCard
import tech.sai9.sevalog.ui.ScanResult
import tech.sai9.sevalog.ui.ScanState
import tech.sai9.sevalog.ui.ScannerOverlay
import tech.sai9.sevalog.ui.SevaTheme
import tech.sai9.sevalog.ui.SignInScreen
import tech.sai9.sevalog.ui.VolunteerApp
import tech.sai9.sevalog.ui.VolunteerViewModel

/** Whole screens against a fake server. Pictures of them go to app/build/outputs/roborazzi. */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [35], qualifiers = "w390dp-h844dp-xhdpi")
class ScreensTest {
    @get:Rule val compose = createComposeRule()
    @get:Rule val folder = TemporaryFolder()
    private val server = FakeServer()
    private val sessions = sessionStore()
    private val api by lazy { apiFor(server, sessions, folder.root.resolve("cache")) }
    private lateinit var model: VolunteerViewModel

    @Before
    fun data() {
        server.answers["GET /volunteer/events"] = FakeServer.ok(
            listOf(
                eventJson("e1", "Community Wall Painting", 10, "registered"),
                eventJson("e2", "Study Material Drive", 60 * 24 * 6),
                eventJson("e3", "Weekend Mentorship", -60 * 24 * 7, "present", ""","check_out_time":"2026-01-01T00:00:00Z","has_ended":true"""),
            ).joinToString(",", "[", "]"),
        )
        server.answers["GET /volunteer/tasks"] = FakeServer.ok(
            """[{"task_id":"t1","title":"Design the event poster","description":"A4, two colours.","status":"in_progress","assigned_to":"$ME","deadline":"2027-01-10T12:30:00.000Z","hours_awarded":"2.00","admin_remarks":"Please use a larger title."},
                {"task_id":"t2","title":"Call the donors","status":"assigned","assigned_to":"someone-else","is_public":true}]""",
        )
        server.answers["GET /volunteer/certificates"] = FakeServer.ok(
            """[{"certificate_id":"c1","type":"event","hours_credited":"3.00","issued_at":"2026-12-25T09:00:00.000Z","description":"<p>x</p>","revoked_at":null,"event_title":"Weekend Mentorship","first_name":"Asha","last_name":"Rao"}]""",
        )
    }

    @After fun close() = server.close()

    private fun waitFor(text: String) = compose.waitUntil(5_000) { compose.onAllNodesWithText(text, substring = true).fetchSemanticsNodes().isNotEmpty() }
    // Runs the app's main thread as well; waitUntil alone only does that when it looks at the screen
    private fun until(condition: () -> Boolean) = compose.waitUntil(5_000) { compose.waitForIdle(); condition() }
    private fun picture(name: String) = compose.onRoot().captureRoboImage("build/outputs/roborazzi/$name.png")

    /** A sheet is a window of its own. */
    private fun sheetPicture(name: String) = compose.onNode(isDialog()).captureRoboImage("build/outputs/roborazzi/$name.png")

    private fun openApp(user: tech.sai9.sevalog.data.User = volunteer) {
        sessions.save(session)
        model = VolunteerViewModel(api, Updates(server.url, 1))
        compose.setContent { SevaTheme { VolunteerApp(user, model, AppLock(sessions)) } }
        waitFor("Your Global Impact")
        waitFor("Community Wall Painting")
    }

    @Test
    fun `signing in`() {
        server.answers["POST /auth/login"] = FakeServer.error(401, "Invalid email or password.", "INVALID_CREDENTIALS")
        compose.setContent { SevaTheme { SignInScreen(api) } }
        compose.onNodeWithText("Sign In to Dashboard").performClick()
        compose.onNodeWithText("Please enter your email address and password.").assertIsDisplayed()
        compose.onNodeWithContentDescription("Email address").performTextInput("asha@example.org")
        compose.onNodeWithContentDescription("Password").performTextInput("secret")
        compose.onNodeWithText("Sign In to Dashboard").performClick()
        waitFor("Invalid email or password.")
        picture("sign-in")
    }

    @Test
    fun `home shows hours, next events and an update`() {
        server.answers["GET /version.json"] = mockwebserver3.MockResponse(body = """{"versionCode":10200,"versionName":"1.2.0"}""")
        openApp(volunteer.copy(emailVerified = false))
        waitFor("Version 1.2.0 is available.")
        compose.onNodeWithText("12.5").assertIsDisplayed()
        compose.onNodeWithText("Check in now").assertIsDisplayed()
        compose.onNodeWithText("2.5").assertIsDisplayed() // hours to the next rank
        server.answers["POST /auth/resend-verification"] = FakeServer.ok("null", "We sent you a new link.")
        compose.onNodeWithText("Send again").performClick()
        waitFor("We sent you a new link.")
        picture("home")
    }

    @Test
    fun `registering for an event`() {
        openApp()
        server.answers["POST /volunteer/events/e2/register"] = FakeServer.ok("{}", "Successfully registered for the event.")
        compose.onNodeWithText("Events").performClick()
        waitFor("Study Material Drive")
        picture("events")
        compose.onNodeWithText("Study Material Drive").performClick()
        waitFor("Bring water.")
        sheetPicture("event")
        compose.onNodeWithText("Register").performClick()
        until { server.sent("POST /volunteer/events/e2/register").size == 1 }
        until { server.sent("GET /volunteer/events").size >= 2 }
    }

    @Test
    fun `submitting a task`() {
        openApp()
        compose.onNodeWithText("Tasks").performClick()
        waitFor("Design the event poster")
        compose.onNodeWithText("Public Tasks").performClick()
        waitFor("Call the donors")
        compose.onNodeWithText("My Tasks").performClick()
        waitFor("Design the event poster")
        picture("tasks")
        compose.onNodeWithText("Design the event poster").performClick()
        waitFor("Please use a larger title.")
        compose.onNodeWithContentDescription("What did you do?").performTextInput("Done")
        server.answers["PATCH /volunteer/tasks/t1/progress"] = FakeServer.ok("{}", "Task updated.")
        compose.onNodeWithText("Submit for Review").performClick()
        until { server.sent("PATCH /volunteer/tasks/t1/progress").isNotEmpty() }
        assertEquals("""{"status":"pending_verification","volunteer_remarks":"Done"}""", server.sent("PATCH /volunteer/tasks/t1/progress").single().body?.utf8())
    }

    @Test
    fun `community stream and ranking`() {
        openApp()
        compose.onAllNodesWithText("Community").onLast().performClick()
        waitFor("Ravi S. earned the \"The First Brick\" badge")
        compose.onNodeWithText("Meera D. published an event").assertIsDisplayed()
        picture("community")
        assertEquals(0, server.sent("GET /volunteer/leaderboard").size)
        compose.onNodeWithText("Top Changemakers").performClick()
        waitFor("Asha R. (you)")
        picture("ranking")
        compose.onNodeWithText("City").performClick()
        until { server.sent("GET /volunteer/leaderboard").last().url.queryParameter("type") == "city" }
    }

    @Test
    fun `the title moves into the header, and a second tap goes back to the top`() {
        openApp()
        compose.onNode(hasScrollToIndexAction()).performScrollToIndex(6)
        picture("scrolled")
        compose.onNodeWithText("Dashboard").performClick()
        compose.waitForIdle()
        compose.onNodeWithText("Hello, Asha").assertIsDisplayed()
    }

    @Test
    @Config(qualifiers = "+night")
    fun `dark mode`() {
        openApp()
        picture("dashboard-dark")
        compose.onNodeWithText("Events").performClick()
        picture("events-dark")
    }

    @Test
    @Config(qualifiers = "w320dp-h640dp-xhdpi", fontScale = 1.3f)
    fun `small phone with large text`() {
        openApp()
        picture("dashboard-small")
        compose.onNodeWithText("Events").performClick()
        picture("events-small")
    }

    @Test
    fun `loading and no connection`() {
        server.answers["GET /volunteer/tasks"] = mockwebserver3.MockResponse(code = 502)
        openApp()
        compose.onNodeWithText("Tasks").performClick()
        waitFor("Try again")
        picture("error")
    }

    @Test
    fun `certificates and signing out`() {
        openApp()
        compose.onNodeWithText("Documents").performClick()
        waitFor("Share")
        compose.onNodeWithText("12.5 / 60 hrs").assertIsDisplayed()
        picture("documents")
        compose.onNodeWithContentDescription("My account").performClick()
        waitFor("Asha Rao")
        picture("account")
        compose.onNodeWithText("Sign Out").performClick()
        compose.onNodeWithText("Go Back").performClick()
        assertEquals(session.token, sessions.session.value?.token)
        compose.onNodeWithText("Sign Out").performClick()
        compose.onNodeWithText("Sign out?").assertIsDisplayed()
        compose.onAllNodesWithText("Sign Out").onLast().performClick()
        until { sessions.session.value == null }
        assertNull(sessions.session.value)
    }

    @Test
    fun `scanning sends one request for many camera pictures`() {
        openApp()
        server.answers["POST /volunteer/events/check-in"] = FakeServer.ok("""{"event_id":"e1","status":"present","hours_logged":"0.00"}""")
        compose.runOnIdle { repeat(20) { model.onCode(qr("checkin")) } }
        until { model.scan is ScanState.Done }
        assertEquals(1, server.sent("POST /volunteer/events/check-in").size)
        assertEquals(ScanState.Done(QrCode.Action.CheckIn, "Community Wall Painting", null), model.scan)

        server.answers["POST /volunteer/events/check-in"] = FakeServer.error(400, "QR code has expired.", "QR_EXPIRED")
        compose.runOnIdle { model.startScan(); model.onCode(qr("checkin")) }
        until { model.scan == ScanState.Failed("QR code has expired.") }
        compose.runOnIdle { model.startScan(); model.onCode("https://example.org") }
        assertEquals(1, compose.runOnIdle { if (model.scan is ScanState.Failed) 1 else 0 })
        assertEquals(2, server.sent("POST /volunteer/events/check-in").size)
    }

    private fun impactCards(name: String) {
        compose.setContent {
            SevaTheme {
                Column(Modifier.padding(16.dp), Arrangement.spacedBy(16.dp)) {
                    ImpactCard(Impact(rank = "Neev Initiate", nextRankHours = 15.0))
                    ImpactCard(Impact(18, 37.25, "Guiding Light", 45.0))
                    ImpactCard(Impact(132, 1204.75, "Neev Visionary", null))
                }
            }
        }
        compose.onNodeWithText("MAX").assertIsDisplayed()
        picture(name)
        for (text in listOf("1204.75", "132", "37.25")) {
            val layouts = mutableListOf<TextLayoutResult>()
            compose.onNodeWithText(text).fetchSemanticsNode().config[SemanticsActions.GetTextLayoutResult].action!!(layouts)
            assertFalse("$text is cut off", layouts.single().hasVisualOverflow)
        }
    }

    @Test
    fun `impact card in its other states`() = impactCards("impact")

    @Test
    @Config(qualifiers = "w360dp-h780dp-xhdpi")
    fun `impact card on a common phone`() = impactCards("impact-360")

    @Test
    @Config(qualifiers = "w320dp-h1200dp-xhdpi", fontScale = 1.3f)
    fun `impact card on a small phone with large text`() = impactCards("impact-small")

    @Test
    fun `scanner frame`() {
        compose.setContent { SevaTheme { Box(Modifier.background(Color(0xFF6B5B4B))) { ScannerOverlay(sending = false, torchOn = false, {}, {}) } } }
        picture("scanner")
    }

    @Test
    @Config(qualifiers = "+night")
    fun `scan result in dark mode`() {
        compose.setContent { SevaTheme { ScanResult(ScanState.Done(QrCode.Action.CheckOut, "Community Wall Painting", 2.5), {}, {}) } }
        compose.onNode(hasText("2.5 hours credited", substring = true)).assertIsDisplayed()
        picture("scan-result-dark")
    }
}
