package tech.sai9.sevalog.ui

import android.content.Intent
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.CalendarMonth
import androidx.compose.material.icons.outlined.Groups
import androidx.compose.material.icons.outlined.LocationOn
import androidx.compose.material.icons.outlined.Schedule
import androidx.compose.material.icons.outlined.Timer
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.PrimaryTabRow
import androidx.compose.material3.Tab
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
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
import androidx.compose.ui.unit.dp
import androidx.core.net.toUri
import kotlinx.coroutines.delay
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

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun EventsScreen(model: VolunteerViewModel, onEvent: (String) -> Unit, modifier: Modifier = Modifier) {
    var tab by rememberSaveable { mutableIntStateOf(0) }
    val now = rememberNow()
    Column(modifier) {
        PrimaryTabRow(tab) {
            listOf("Upcoming", "My events", "Past").forEachIndexed { i, label -> Tab(tab == i, { tab = i }, text = { Text(label) }) }
        }
        LoadedList(model.events) { events ->
            val lists = EventLists(events, now)
            val shown = when (tab) {
                0 -> lists.upcoming
                1 -> lists.mine
                else -> lists.past
            }
            items(shown, key = { it.id }) { EventCard(it, now) { onEvent(it.id) } }
            if (shown.isEmpty()) emptyMessage(
                when (tab) {
                    0 -> "No upcoming events right now. Please check back soon."
                    1 -> "You have not signed up for an event yet."
                    else -> "No past events."
                },
            )
            item(key = "space") { Text("", Modifier.padding(bottom = 56.dp)) }
        }
    }
}

@Composable
fun EventCard(event: Event, now: Instant, onClick: () -> Unit) {
    SevaCard(onClick = onClick) {
        Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(12.dp), Alignment.Top) {
            Text(event.title, Modifier.weight(1f), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
            StatePill(event.stateAt(now))
        }
        IconLine(Icons.Outlined.CalendarMonth, event.dayText())
        if (event.timeText().isNotEmpty()) IconLine(Icons.Outlined.Schedule, event.timeText())
        event.locationName?.let { IconLine(Icons.Outlined.LocationOn, it) }
    }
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

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun EventSheet(event: Event, model: VolunteerViewModel, onScan: () -> Unit, onClose: () -> Unit) {
    ModalBottomSheet(onClose, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)) {
        EventDetails(event, model, onScan)
    }
}

@Composable
fun EventDetails(event: Event, model: VolunteerViewModel, onScan: () -> Unit) {
    val context = LocalContext.current
    val state = event.stateAt(rememberNow())
    var askWithdraw by remember { mutableStateOf(false) }
    Column(
        Modifier.verticalScroll(rememberScrollState()).padding(horizontal = 24.dp).padding(bottom = 24.dp).navigationBarsPadding(),
        Arrangement.spacedBy(12.dp),
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            StatePill(state)
            event.category?.let { Pill(it) }
        }
        Text(event.title, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold)
        IconLine(Icons.Outlined.CalendarMonth, event.dayText())
        if (event.timeText().isNotEmpty()) IconLine(Icons.Outlined.Schedule, event.timeText())
        listOfNotNull(event.locationName, event.locationAddress).takeIf { it.isNotEmpty() }?.let {
            IconLine(Icons.Outlined.LocationOn, it.joinToString(", "))
        }
        IconLine(Icons.Outlined.Groups, event.maxVolunteers?.let { "${event.registrations} of $it places taken" } ?: "${event.registrations} signed up")
        if (state == EventState.CanRegister || state == EventState.CanJoinWaitlist) parseInstant(event.deadline)?.let {
            IconLine(Icons.Outlined.Timer, "Sign up until ${it.dayAndTimeText()}")
        }
        if (event.myStatus == "present") {
            val times = listOfNotNull(
                parseInstant(event.checkInTime)?.let { "Checked in ${it.dayAndTimeText()}" },
                parseInstant(event.checkOutTime)?.let { "Checked out ${it.dayAndTimeText()}" },
                event.hours?.takeIf { it > 0 }?.let { "${hoursLabel(it)} credited" },
            )
            if (times.isNotEmpty()) Text(times.joinToString("\n"), style = MaterialTheme.typography.bodyMedium)
        }
        event.description?.takeIf { it.isNotBlank() }?.let { Text(it) }

        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            val place = listOfNotNull(event.locationName, event.locationAddress).joinToString(", ")
            val map = event.mapsLink?.takeIf { it.startsWith("https://") }?.toUri() ?: "geo:0,0".toUri().buildUpon().encodedOpaquePart("0,0?q=" + android.net.Uri.encode(place)).build()
            if (place.isNotEmpty()) OutlinedButton({ context.openWith(map) }) { Text("Map") }
            event.contactPhone?.takeIf { it.isNotBlank() }?.let { phone ->
                OutlinedButton({ context.openWith(android.net.Uri.fromParts("tel", phone, null), Intent.ACTION_DIAL) }) {
                    Text("Call ${event.contactName ?: "contact"}")
                }
            }
        }

        val wide = Modifier.fillMaxWidth()
        when (state) {
            EventState.CanRegister -> Button({ model.register(event.id) }, wide, enabled = !model.busy) { Text("Register") }
            EventState.CanJoinWaitlist -> Button({ model.register(event.id) }, wide, enabled = !model.busy) { Text("Join Waitlist") }
            EventState.CanCheckIn -> Button(onScan, wide) { Text("Scan QR to Check In") }
            EventState.CanCheckOut -> Button(onScan, wide) { Text("Scan QR to Check Out") }
            EventState.Registered -> Text("Check-in opens 30 minutes before the start.", color = MaterialTheme.colorScheme.onSurfaceVariant)
            else -> Unit
        }
        if (event.canWithdraw) OutlinedButton({ askWithdraw = true }, wide, enabled = !model.busy) {
            Text(if (state == EventState.Waitlisted) "Leave Waitlist" else "Withdraw")
        }
    }
    if (askWithdraw) AlertDialog(
        onDismissRequest = { askWithdraw = false },
        title = { Text("Withdraw from this event?") },
        text = { Text("Your place goes to the next person on the waitlist.") },
        confirmButton = {
            TextButton({
                askWithdraw = false
                model.withdraw(event.id)
            }) { Text("Withdraw", color = MaterialTheme.colorScheme.error) }
        },
        dismissButton = { TextButton({ askWithdraw = false }) { Text("Go Back") } },
    )
}
