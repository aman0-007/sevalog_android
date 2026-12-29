package tech.sai9.sevalog.ui

import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.core.net.toUri
import tech.sai9.sevalog.R
import tech.sai9.sevalog.data.Badge
import tech.sai9.sevalog.data.EventLists
import tech.sai9.sevalog.data.EventState
import tech.sai9.sevalog.data.User
import tech.sai9.sevalog.data.stateAt

@Composable
fun DashboardScreen(user: User, model: VolunteerViewModel, frame: PageFrame, onEvent: (String) -> Unit, onTab: (Tab) -> Unit) {
    val context = LocalContext.current
    val now = rememberNow()
    Page(frame, "Hello, ${user.firstName}", model.dashboard, now.longDayText()) { dashboard ->
        model.update?.let { release ->
            item(key = "update") {
                Notice("Version ${release.versionName} is available.", R.drawable.ic_download, "Download") { context.openWith(model.updateUrl.toUri()) }
            }
        }
        if (!user.emailVerified) item(key = "email") {
            Notice("Confirm your email address to sign up for events. We sent a link to ${user.email}.", R.drawable.ic_mail, "Send again", model::resendVerification)
        }
        item(key = "impact") { ImpactCard(dashboard.impact) }

        val lists = EventLists(model.events.value.orEmpty(), now)
        item(key = "scan") {
            val current = lists.mine.firstOrNull { it.stateAt(now) in setOf(EventState.CanCheckIn, EventState.CanCheckOut) }
            Group({
                when (current?.stateAt(now)) {
                    EventState.CanCheckIn -> GroupRow(R.drawable.ic_scan_qr_code, "Time to check in", "Scan the QR code of ${current.title}", Tone.Good, frame.onScan)
                    EventState.CanCheckOut -> GroupRow(R.drawable.ic_scan_qr_code, "Remember to check out", "Scan again when you leave ${current.title}", Tone.Warning, frame.onScan)
                    else -> GroupRow(R.drawable.ic_scan_qr_code, "Scan QR", "Check in or out of an event", onClick = frame.onScan)
                }
            })
        }

        val badges = dashboard.impact.badges
        if (badges.isNotEmpty()) {
            item(key = "badges-title") { SectionTitle("My badges") }
            item(key = "badges") { Badges(badges) }
        }

        item(key = "mine-title") { SectionTitle("My next events", "View All") { onTab(Tab.Events) } }
        items(lists.mine.take(3), key = { it.id }) { EventCard(it, now, Modifier.animateItem()) { onEvent(it.id) } }
        if (lists.mine.isEmpty()) item(key = "find") {
            if (model.events.value == null) Placeholder()
            else SevaCard { EmptyState(R.drawable.ic_calendar, "Nothing planned yet", "Sign up for an event and it shows here.", "Find an event") { onTab(Tab.Events) } }
        }

        val feed = model.feed.value.orEmpty().take(3)
        if (feed.isNotEmpty()) {
            item(key = "feed-title") { SectionTitle("Community", "View All") { onTab(Tab.Community) } }
            item(key = "feed") { Group(*feed.map { post -> @Composable { PostRow(post) } }.toTypedArray()) }
        }
    }
}

@Composable
private fun Badges(badges: List<Badge>) = Row(Modifier.horizontalScroll(rememberScrollState()), Arrangement.spacedBy(10.dp)) {
    badges.forEach { BadgeCard(it.name) }
}
