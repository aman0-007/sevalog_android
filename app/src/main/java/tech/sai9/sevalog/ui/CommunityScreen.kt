package tech.sai9.sevalog.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import tech.sai9.sevalog.R
import tech.sai9.sevalog.data.Board
import tech.sai9.sevalog.data.FeedPost
import tech.sai9.sevalog.data.Person
import tech.sai9.sevalog.data.Ranking
import tech.sai9.sevalog.data.parseInstant

@Composable
fun CommunityScreen(model: VolunteerViewModel, frame: PageFrame) {
    var view by rememberSaveable { mutableIntStateOf(0) }
    var boardIndex by rememberSaveable { mutableIntStateOf(0) }
    val board = Board.entries[boardIndex]
    val loader: Loader<List<Person>> = if (view == 0) model.feed else model.boards.getValue(board)
    LaunchedEffect(loader) { loader.loadOnce() }
    Page(
        frame, "Community", loader,
        controls = {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Segments(listOf("Live Stream", "Top Changemakers"), view) { view = it }
                if (view == 1) Segments(Board.entries.map { it.label }, boardIndex) { boardIndex = it }
            }
        },
    ) { people ->
        val posts = people.filterIsInstance<FeedPost>()
        val ranking = people.filterIsInstance<Ranking>()
        when {
            posts.isNotEmpty() -> item(key = "posts") { Group(*posts.map { post -> @Composable { PostRow(post) } }.toTypedArray()) }
            ranking.isNotEmpty() -> item(key = "ranking") { Group(*ranking.mapIndexed { i, row -> @Composable { RankingRow(i + 1, row) } }.toTypedArray()) }
            view == 0 -> item(key = "empty") { EmptyState(R.drawable.ic_activity, "No recent activity", "Badges and events of the community appear here.") }
            else -> item(key = "empty") { EmptyState(R.drawable.ic_trophy, "No ranking yet", "Ranks appear once service hours are recorded.") }
        }
    }
}

@Composable
fun PostRow(post: FeedPost) = Row(Modifier.fillMaxWidth().padding(16.dp), Arrangement.spacedBy(14.dp)) {
    Initials(post)
    Column(Modifier.weight(1f), Arrangement.spacedBy(3.dp)) {
        Text(
            buildAnnotatedString {
                withStyle(SpanStyle(fontWeight = FontWeight.Bold)) { append(post.shownName) }
                append(" ${post.sentence}")
            },
            style = MaterialTheme.typography.bodyMedium,
        )
        post.eventTitle?.let { Text(it, style = MaterialTheme.typography.titleSmall, color = MaterialTheme.colorScheme.primary) }
        parseInstant(post.timestamp)?.let {
            Text(it.dayAndTimeText(), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
    }
}

private val Medals = listOf(Color(0xFFF59E0B), Color(0xFF94A3B8), Color(0xFFB45309))

@Composable
private fun RankingRow(place: Int, row: Ranking) {
    val colors = MaterialTheme.colorScheme
    Row(
        Modifier.fillMaxWidth().background(if (row.isMe) colors.primaryContainer else Color.Transparent).padding(horizontal = 16.dp, vertical = 12.dp),
        Arrangement.spacedBy(12.dp),
        Alignment.CenterVertically,
    ) {
        val medal = Medals.getOrNull(place - 1)
        Box(
            Modifier.size(28.dp).then(if (medal != null) Modifier.background(medal.copy(alpha = 0.16f), CircleShape).border(1.5.dp, medal, CircleShape) else Modifier),
            Alignment.Center,
        ) { Text("$place", style = MaterialTheme.typography.labelMedium, color = if (medal != null) colors.onSurface else colors.onSurfaceVariant) }
        Initials(row)
        Column(Modifier.weight(1f)) {
            Text(row.shownName + if (row.isMe) " (you)" else "", style = MaterialTheme.typography.titleSmall)
            row.group?.takeIf { it.isNotBlank() }?.let { Text(it, style = MaterialTheme.typography.bodySmall, color = colors.onSurfaceVariant) }
        }
        Text("${hoursText(row.hours)} hrs", style = MaterialTheme.typography.titleSmall, color = colors.primary)
    }
}

@Composable
private fun Initials(person: Person) = Box(Modifier.size(38.dp).background(MaterialTheme.colorScheme.surfaceContainerHigh, CircleShape), Alignment.Center) {
    Text((person.firstName ?: "V").take(1) + person.lastInitial.orEmpty(), style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.primary)
}
