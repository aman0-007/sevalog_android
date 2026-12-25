package tech.sai9.sevalog.data

import java.time.Duration
import java.time.Instant

/** What a volunteer can do with an event now, or how it ended. Same rules as on the website. */
sealed interface EventState {
    data object CanRegister : EventState
    data object CanJoinWaitlist : EventState
    data object RegistrationClosed : EventState
    data object Registered : EventState
    data object CanCheckIn : EventState
    data object Waitlisted : EventState
    data object CanCheckOut : EventState
    data object Attended : EventState
    data object Absent : EventState
    data object NotRecorded : EventState
    data object Ended : EventState
    data object Cancelled : EventState
}

private val CHECK_IN_OPENS_BEFORE = Duration.ofMinutes(30)

fun Event.stateAt(now: Instant): EventState {
    if (status == "cancelled") return EventState.Cancelled
    val over = isOver(now)
    return when (myStatus) {
        "present" -> if (checkOutTime != null || status == "completed") EventState.Attended else EventState.CanCheckOut
        "absent" -> EventState.Absent
        "registered" -> when {
            over -> EventState.NotRecorded
            now >= startsAt - CHECK_IN_OPENS_BEFORE -> EventState.CanCheckIn
            else -> EventState.Registered
        }
        "waitlisted" -> if (over) EventState.Ended else EventState.Waitlisted
        else -> when {
            over -> EventState.Ended
            !registrationOpen -> EventState.RegistrationClosed
            isFull -> EventState.CanJoinWaitlist
            else -> EventState.CanRegister
        }
    }
}

class EventLists(events: List<Event>, now: Instant) {
    val past = events.filter { it.isOver(now) }.sortedByDescending { it.startsAt }
    val upcoming = events.filterNot { it.isOver(now) }.sortedBy { it.startsAt }
    val mine = upcoming.filter { it.isMine }
}
