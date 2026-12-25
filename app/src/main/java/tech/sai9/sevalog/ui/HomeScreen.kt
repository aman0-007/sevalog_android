package tech.sai9.sevalog.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.MarkEmailUnread
import androidx.compose.material.icons.outlined.SystemUpdate
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.net.toUri
import tech.sai9.sevalog.data.EventLists
import tech.sai9.sevalog.data.Impact
import tech.sai9.sevalog.data.User

@Composable
fun HomeScreen(user: User, model: VolunteerViewModel, onEvent: (String) -> Unit, onAllEvents: () -> Unit, modifier: Modifier = Modifier) {
    val context = LocalContext.current
    val now = rememberNow()
    LoadedList(model.dashboard, modifier) { dashboard ->
        model.update?.let { release ->
            item(key = "update") {
                Notice("Version ${release.versionName} is available.", Icons.Outlined.SystemUpdate) {
                    TextButton({ context.openWith(model.updateUrl.toUri()) }) { Text("Download") }
                }
            }
        }
        if (!user.emailVerified) item(key = "email") {
            Notice("Confirm your email address to sign up for events. We sent a link to ${user.email}.", Icons.Outlined.MarkEmailUnread) {
                TextButton(model::resendVerification, enabled = !model.busy) { Text("Send again") }
            }
        }
        item(key = "impact") { ImpactCard(dashboard.impact) }

        val lists = EventLists(model.events.value.orEmpty(), now)
        item(key = "mine-title") { SectionTitle("My next events") }
        items(lists.mine.take(3), key = { it.id }) { EventCard(it, now) { onEvent(it.id) } }
        if (lists.mine.isEmpty()) item(key = "find") {
            SevaCard {
                Text(if (model.events.value == null) "Loading your events..." else "You have not signed up for an event yet.")
                TextButton(onAllEvents) { Text("Find an event") }
            }
        }
        // Room for the scan button
        item(key = "space") { Text("", Modifier.padding(bottom = 56.dp)) }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun ImpactCard(impact: Impact) {
    Surface(color = MaterialTheme.colorScheme.primary, shape = RoundedCornerShape(20.dp)) {
        Column(Modifier.fillMaxWidth().padding(20.dp), Arrangement.spacedBy(12.dp)) {
            Row(horizontalArrangement = Arrangement.spacedBy(40.dp)) {
                Figure(hoursText(impact.hours), "hours of seva")
                Figure(impact.activities.toString(), if (impact.activities == 1) "activity" else "activities")
            }
            val missing = impact.nextRankHours?.minus(impact.hours)?.takeIf { it > 0 }
            val rank = listOfNotNull(impact.rank?.let { "Rank: $it" }, missing?.let { "${hoursLabel(it)} to the next rank" })
            if (rank.isNotEmpty()) Text(rank.joinToString("  •  "), style = MaterialTheme.typography.bodyMedium)
            if (impact.badges.isNotEmpty()) FlowRow(
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) { impact.badges.forEach { Pill(it.name, Tone.Info) } }
        }
    }
}

@Composable
private fun Figure(value: String, label: String) {
    Column {
        Text(value, style = MaterialTheme.typography.displaySmall, fontWeight = FontWeight.Bold)
        Text(label, style = MaterialTheme.typography.bodyMedium)
    }
}
