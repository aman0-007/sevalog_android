package tech.sai9.sevalog.ui

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.net.toUri
import kotlinx.coroutines.delay
import tech.sai9.sevalog.R
import tech.sai9.sevalog.data.Event
import tech.sai9.sevalog.data.EventLists
import tech.sai9.sevalog.data.EventState
import tech.sai9.sevalog.data.parseInstant
import tech.sai9.sevalog.data.stateAt
import java.time.Instant

/** The current time, so that "Check in" appears without reloading. */
@Composable
fun rememberNow(): Instant {
    var now by remember { mutableStateOf(Instant.now()) }
    LaunchedEffect(Unit) {
        while (true) {
            delay(30_000)
            now = Instant.now()
        }
    }
    return now
}

@Composable
fun EventsScreen(model: VolunteerViewModel, frame: PageFrame, onEvent: (String) -> Unit) {
    var view by rememberSaveable { mutableIntStateOf(0) }
    val now = rememberNow()
    Page(frame, "Events", model.events, controls = { Segments(listOf("Upcoming", "My events", "Past"), view) { view = it } }) { events ->
        val lists = EventLists(events, now)
        val shown = listOf(lists.upcoming, lists.mine, lists.past)[view]
        items(shown, key = { it.id }) { EventCard(it, now, Modifier.animateItem()) { onEvent(it.id) } }
        if (shown.isEmpty()) item(key = "empty") {
            when (view) {
                0 -> EmptyState(R.drawable.ic_calendar, "No upcoming events", "New seva drives appear here. Please check back soon.")
                1 -> EmptyState(R.drawable.ic_calendar, "Nothing planned yet", "You have not signed up for an event yet.", "Find an event") { view = 0 }
                else -> EmptyState(R.drawable.ic_calendar, "No past events", "Events that are over appear here.")
            }
        }
    }
}

@Composable
fun EventCard(event: Event, now: Instant, modifier: Modifier = Modifier, onClick: () -> Unit) {
    SevaCard(modifier, onClick, padding = 14.dp) {
        Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
            DateTile(event)
            Column(Modifier.weight(1f), Arrangement.spacedBy(5.dp)) {
                Text(event.title, style = MaterialTheme.typography.titleMedium, maxLines = 2, overflow = TextOverflow.Ellipsis)
                if (event.timeText().isNotEmpty()) IconLine(R.drawable.ic_clock, event.timeText())
                event.locationName?.let { IconLine(R.drawable.ic_map_pin, it) }
                Row(Modifier.padding(top = 4.dp)) { StatePill(event.stateAt(now)) }
            }
        }
    }
}

/** The date as on the website's tickets */
@Composable
private fun DateTile(event: Event) = Column(
    Modifier.width(58.dp).background(MaterialTheme.colorScheme.surfaceContainerHigh, RoundedCornerShape(14.dp)).padding(vertical = 10.dp),
    horizontalAlignment = Alignment.CenterHorizontally,
) {
    Text(event.monthText(), style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.primary)
    Text(event.dayNumber(), fontSize = 23.sp, lineHeight = 28.sp, fontWeight = FontWeight.ExtraBold)
    Text(event.weekdayText(), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
}

@Composable
private fun StatePill(state: EventState) = when (state) {
    EventState.CanRegister -> Pill("Open", Tone.Info)
    EventState.CanJoinWaitlist -> Pill("Full", Tone.Warning)
    EventState.RegistrationClosed -> Pill("Closed")
    EventState.Registered -> Pill("Registered", Tone.Good)
    EventState.CanCheckIn -> Pill("Check in now", Tone.Good)
    EventState.Waitlisted -> Pill("Waitlist", Tone.Warning)
    EventState.CanCheckOut -> Pill("Checked in", Tone.Good)
    EventState.Attended -> Pill("Attended", Tone.Good)
    EventState.Absent -> Pill("Absent", Tone.Bad)
    EventState.NotRecorded -> Pill("Not recorded")
    EventState.Ended -> Pill("Ended")
    EventState.Cancelled -> Pill("Cancelled", Tone.Bad)
}

@Composable
fun EventSheet(event: Event, model: VolunteerViewModel, message: String?, onScan: () -> Unit, onClose: () -> Unit) {
    val context = LocalContext.current
    val state = event.stateAt(rememberNow())
    var askWithdraw by remember { mutableStateOf(false) }
    Sheet(
        message, onClose,
        actions = {
            when (state) {
                EventState.CanRegister -> SevaButton("Register", busy = model.busy) { model.register(event.id) }
                EventState.CanJoinWaitlist -> SevaButton("Join Waitlist", busy = model.busy) { model.register(event.id) }
                EventState.CanCheckIn -> SevaButton("Scan QR to Check In", icon = R.drawable.ic_scan_qr_code, onClick = onScan)
                EventState.CanCheckOut -> SevaButton("Scan QR to Check Out", icon = R.drawable.ic_scan_qr_code, onClick = onScan)
                else -> Unit
            }
            if (event.canWithdraw) SevaButton(
                if (state == EventState.Waitlisted) "Leave Waitlist" else "Withdraw", kind = ButtonKind.Danger, busy = model.busy,
            ) { askWithdraw = true }
        },
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            StatePill(state)
            event.category?.let { Pill(it) }
        }
        Text(event.title, style = MaterialTheme.typography.headlineSmall)
        if (state == EventState.Registered) Text(
            "Check-in opens 30 minutes before the start.", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant,
        )

        val place = listOfNotNull(event.locationName, event.locationAddress).distinct().joinToString(", ")
        val phone = event.contactPhone?.takeIf { it.isNotBlank() }
        val deadline = parseInstant(event.deadline)?.takeIf { state == EventState.CanRegister || state == EventState.CanJoinWaitlist }
        Group(
            { GroupRow(R.drawable.ic_calendar, event.dayText(), event.timeText().ifEmpty { null }) },
            if (place.isEmpty()) null else { { GroupRow(R.drawable.ic_map_pin, event.locationName ?: place, event.locationAddress?.takeIf { it != event.locationName }, Tone.Bad, { context.openMap(event, place) }) } },
            if (event.contactName == null && phone == null) null else {
                {
                    GroupRow(
                        R.drawable.ic_phone, event.contactName ?: "Contact", if (phone != null) "Call $phone" else "Contact person", Tone.Good,
                        phone?.let { { context.openWith(Uri.fromParts("tel", it, null), Intent.ACTION_DIAL) } },
                    )
                }
            },
            { GroupRow(R.drawable.ic_users, event.maxVolunteers?.let { "${event.registrations} of $it places taken" } ?: "${event.registrations} signed up", tone = Tone.Neutral) },
            deadline?.let { { GroupRow(R.drawable.ic_timer, "Sign up until ${it.dayAndTimeText()}", tone = Tone.Warning) } },
        )

        val times = if (event.myStatus != "present") emptyList() else listOfNotNull(
            parseInstant(event.checkInTime)?.let { "Checked in ${it.dayAndTimeText()}" },
            parseInstant(event.checkOutTime)?.let { "Checked out ${it.dayAndTimeText()}" },
            event.hours?.takeIf { it > 0 }?.let { "${hoursLabel(it)} credited" },
        )
        if (times.isNotEmpty()) TextBlock("Your attendance", times.joinToString("\n"))
        event.description?.takeIf { it.isNotBlank() }?.let { TextBlock("About this activity", it) }
    }
    if (askWithdraw) Confirm(
        "Withdraw from this event?", "Your place goes to the next person on the waitlist.", "Withdraw",
        onConfirm = {
            askWithdraw = false
            model.withdraw(event.id)
        },
        onDismiss = { askWithdraw = false },
    )
}

private fun Context.openMap(event: Event, place: String) = openWith(
    event.mapsLink?.takeIf { it.startsWith("https://") }?.toUri()
        ?: "geo:0,0".toUri().buildUpon().encodedOpaquePart("0,0?q=" + Uri.encode(place)).build(),
)
