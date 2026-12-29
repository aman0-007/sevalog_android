package tech.sai9.sevalog

import androidx.test.core.app.ApplicationProvider
import mockwebserver3.Dispatcher
import mockwebserver3.MockResponse
import mockwebserver3.MockWebServer
import mockwebserver3.RecordedRequest
import tech.sai9.sevalog.data.Session
import tech.sai9.sevalog.data.SessionStore
import tech.sai9.sevalog.data.SevaApi
import tech.sai9.sevalog.data.User
import tech.sai9.sevalog.data.Vault
import java.io.File
import java.time.Instant
import java.time.temporal.ChronoUnit
import java.util.Base64

/** The JVM has no Android key store. */
object OpenVault : Vault {
    override fun seal(plain: ByteArray) = plain.reversedArray()
    override fun open(sealed: ByteArray) = sealed.reversedArray()
}

const val ME = "11111111-1111-4111-8111-111111111111"
val volunteer = User(ME, "volunteer", "Asha", "Rao", "asha@example.org", emailVerified = true)

fun qr(action: String, event: String = "e1"): String {
    fun part(text: String) = Base64.getUrlEncoder().withoutPadding().encodeToString(text.toByteArray())
    return "${part("""{"alg":"HS256"}""")}.${part("""{"eventId":"$event","action":"$action","nonce":"n","iat":1,"exp":2}""")}.signature"
}

/** An event in the shape of the API. Times are relative to now, in minutes. */
fun eventJson(id: String, title: String, startsIn: Long, status: String? = null, extra: String = ""): String {
    val zone = tech.sai9.sevalog.data.INDIA
    val start = Instant.now().plus(startsIn, ChronoUnit.MINUTES).atZone(zone)
    val end = start.plusMinutes(1).let { if (it.toLocalDate() == start.toLocalDate()) start.toLocalDate().atTime(23, 59, 59) else start.toLocalDateTime() }
    return """{"event_id":"$id","title":"$title","description":"Bring water.","category":"Wall Painting","event_date":"${start.toLocalDate()}",
        "start_time":"${start.toLocalTime().withNano(0)}","end_time":"${end.toLocalTime().withNano(0)}","location_name":"Community Hall","location_address":"Chembur, Mumbai",
        "google_maps_link":null,"contact_person_name":"Ravi","contact_person_phone":"9000000002","volunteers_needed":5,"max_volunteers":10,
        "registration_deadline":null,"status":"published","dynamic_status":"upcoming","has_ended":false,"registration_open":true,"is_full":false,
        "can_withdraw":false,"current_registrations":4,"attendance_id":null,"user_registration_status":${status?.let { "\"$it\"" }},
        "check_in_time":null,"check_out_time":null,"hours_logged":null $extra}"""
}

class FakeServer : AutoCloseable {
    private val server = MockWebServer()
    val requests = mutableListOf<RecordedRequest>()
    val answers = mutableMapOf(
        "GET /auth/me" to ok("""{"userId":"$ME","role":"volunteer","adminLevel":null,"emailVerified":true,"firstName":"Asha","lastName":"Rao","fullName":"Asha Rao","email":"asha@example.org"}"""),
        // PostgreSQL numerics arrive as text
        "GET /volunteer/dashboard" to ok("""{"impact":{"total_activities_attended":4,"total_hours_logged":"12.50","current_rank":"Seva Starter","current_rank_icon":"x","next_rank_hours":15,"earned_badges":[{"badge_id":1,"name":"The First Brick","icon_name":"x"}]},"upcomingEvents":[],"recentHistory":[]}"""),
        "GET /volunteer/events" to ok("[]"),
        "GET /volunteer/tasks" to ok("[]"),
        "GET /volunteer/certificates" to ok("[]"),
        "GET /volunteer/feed" to ok("""[{"log_id":7,"action":"Earned the \"The First Brick\" badge! 🎉","timestamp":"2026-12-25T09:00:00.000Z","first_name":"Ravi","last_name_initial":"S","event_title":null},
            {"log_id":6,"action":"Event Published","timestamp":"2026-12-24T09:00:00.000Z","first_name":"Meera","last_name_initial":"D","event_title":"Study Material Drive"}]"""),
        "GET /volunteer/leaderboard" to ok("""[{"first_name":"Meera","last_name_initial":"D","group_tag":"Global","total_hours":"42.50","is_me":false},
            {"first_name":"Ravi","last_name_initial":"S","group_tag":"Global","total_hours":"30.00","is_me":false},
            {"first_name":"Asha","last_name_initial":"R","group_tag":"Global","total_hours":"12.50","is_me":true},
            {"first_name":"Omar","last_name_initial":"K","group_tag":"Global","total_hours":"3.00","is_me":false}]"""),
    )

    init {
        server.dispatcher = object : Dispatcher() {
            override fun dispatch(request: RecordedRequest): MockResponse {
                synchronized(requests) { requests += request }
                return answers["${request.method} ${request.url.encodedPath}"] ?: error(404, "Not here", "NOT_FOUND")
            }
        }
        server.start()
    }

    val url get() = server.url("/").toString().trimEnd('/')
    fun sent(line: String) = synchronized(requests) { requests.filter { "${it.method} ${it.url.encodedPath}" == line } }
    override fun close() = server.close()

    companion object {
        fun ok(data: String, message: String = "ok") = MockResponse(body = """{"success":true,"message":"$message","data":$data}""")
        fun error(status: Int, message: String, code: String) = MockResponse(code = status, body = """{"success":false,"code":"$code","message":"$message"}""")
    }
}

fun sessionStore() = SessionStore(ApplicationProvider.getApplicationContext(), OpenVault)
fun apiFor(server: FakeServer, sessions: SessionStore, cache: File) = SevaApi(server.url, sessions, cache)
val session = Session("token-1", volunteer)
