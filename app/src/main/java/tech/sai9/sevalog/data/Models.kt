package tech.sai9.sevalog.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime
import java.time.OffsetDateTime
import java.time.ZoneId

/** Event dates and times are local times in India, wherever the phone is. */
val INDIA: ZoneId = ZoneId.of("Asia/Kolkata")

fun parseInstant(value: String?): Instant? = value?.let { runCatching { OffsetDateTime.parse(it).toInstant() }.getOrNull() }

@Serializable
data class User(
    val userId: String,
    val role: String,
    val firstName: String,
    val lastName: String,
    val email: String,
    val emailVerified: Boolean = true,
)

@Serializable
data class Session(val token: String, val user: User)

@Serializable
data class Event(
    @SerialName("event_id") val id: String,
    val title: String,
    val description: String? = null,
    val category: String? = null,
    @SerialName("event_date") val date: String,
    @SerialName("start_time") val startTime: String? = null,
    @SerialName("end_time") val endTime: String? = null,
    @SerialName("location_name") val locationName: String? = null,
    @SerialName("location_address") val locationAddress: String? = null,
    @SerialName("google_maps_link") val mapsLink: String? = null,
    @SerialName("contact_person_name") val contactName: String? = null,
    @SerialName("contact_person_phone") val contactPhone: String? = null,
    @SerialName("max_volunteers") val maxVolunteers: Int? = null,
    @SerialName("current_registrations") val registrations: Int = 0,
    @SerialName("registration_deadline") val deadline: String? = null,
    @SerialName("registration_open") val registrationOpen: Boolean = false,
    @SerialName("dynamic_status") val status: String? = null,
    @SerialName("has_ended") val hasEnded: Boolean = false,
    @SerialName("is_full") val isFull: Boolean = false,
    @SerialName("can_withdraw") val canWithdraw: Boolean = false,
    @SerialName("user_registration_status") val myStatus: String? = null,
    @SerialName("check_in_time") val checkInTime: String? = null,
    @SerialName("check_out_time") val checkOutTime: String? = null,
    @SerialName("hours_logged") val hours: Double? = null,
) {
    val day: LocalDate get() = LocalDate.parse(date.take(10))
    val startsAt: Instant get() = moment(startTime, LocalTime.MIDNIGHT)
    val endsAt: Instant get() = moment(endTime, LocalTime.of(23, 59))
    val isMine: Boolean get() = myStatus in setOf("registered", "waitlisted", "present", "absent")

    fun isOver(now: Instant): Boolean = hasEnded || status == "completed" || status == "cancelled" || endsAt < now

    private fun moment(time: String?, fallback: LocalTime) =
        day.atTime(time?.let(LocalTime::parse) ?: fallback).atZone(INDIA).toInstant()
}

/** The answer to registering, checking in and checking out. */
@Serializable
data class Attendance(
    @SerialName("event_id") val eventId: String,
    val status: String,
    @SerialName("hours_logged") val hours: Double? = null,
)

@Serializable
data class Badge(val name: String)

@Serializable
data class Impact(
    @SerialName("total_activities_attended") val activities: Int = 0,
    @SerialName("total_hours_logged") val hours: Double = 0.0,
    @SerialName("current_rank") val rank: String? = null,
    @SerialName("next_rank_hours") val nextRankHours: Double? = null,
    @SerialName("earned_badges") val badges: List<Badge> = emptyList(),
)

@Serializable
data class Dashboard(val impact: Impact = Impact())

@Serializable
data class Task(
    @SerialName("task_id") val id: String,
    val title: String,
    val description: String? = null,
    val status: String,
    val deadline: String? = null,
    @SerialName("assigned_to") val assignedTo: String? = null,
    @SerialName("event_title") val eventTitle: String? = null,
    @SerialName("hours_awarded") val hours: Double? = null,
    @SerialName("volunteer_remarks") val volunteerRemarks: String? = null,
    @SerialName("admin_remarks") val adminRemarks: String? = null,
) {
    val isClosed: Boolean get() = status == "completed" || status == "cancelled"
}

@Serializable
data class Certificate(
    @SerialName("certificate_id") val id: String,
    val type: String,
    @SerialName("hours_credited") val hours: Double? = null,
    @SerialName("issued_at") val issuedAt: String? = null,
    @SerialName("event_title") val title: String? = null,
)

/** People in the community are shown as "Ravi S." */
interface Person {
    val firstName: String?
    val lastInitial: String?
    val shownName: String get() = listOfNotNull(firstName ?: "Volunteer", lastInitial?.takeIf { it.isNotBlank() }?.let { "$it." }).joinToString(" ")
}

@Serializable
data class FeedPost(
    val action: String,
    val timestamp: String? = null,
    @SerialName("first_name") override val firstName: String? = null,
    @SerialName("last_name_initial") override val lastInitial: String? = null,
    @SerialName("event_title") val eventTitle: String? = null,
) : Person {
    /** Follows the name: "Meera D. published an event" */
    val sentence: String get() = when (action) {
        "Event Published" -> "published an event"
        "Event Completed" -> "completed an event"
        "Event Cancelled" -> "cancelled an event"
        else -> action.replaceFirstChar { it.lowercase() }
    }
}

@Serializable
data class Ranking(
    @SerialName("first_name") override val firstName: String? = null,
    @SerialName("last_name_initial") override val lastInitial: String? = null,
    @SerialName("group_tag") val group: String? = null,
    @SerialName("total_hours") val hours: Double = 0.0,
    @SerialName("is_me") val isMe: Boolean = false,
) : Person

/** The value is the name in the API. */
enum class Board(val type: String, val label: String) { Global("global", "Global"), City("city", "City"), College("college", "College") }
