package tech.sai9.sevalog.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import tech.sai9.sevalog.R
import tech.sai9.sevalog.data.Task
import tech.sai9.sevalog.data.User
import tech.sai9.sevalog.data.parseInstant
import java.time.Instant

private const val MAX_REMARKS = 2000

@Composable
fun TasksScreen(user: User, model: VolunteerViewModel, frame: PageFrame, onTask: (String) -> Unit) {
    var view by rememberSaveable { mutableIntStateOf(0) }
    val now = rememberNow()
    Page(frame, "Tasks", model.tasks, controls = { Segments(listOf("My Tasks", "Public Tasks"), view) { view = it } }) { tasks ->
        val (mine, others) = tasks.partition { it.assignedTo == user.userId }
        if (view == 0) {
            val (done, open) = mine.partition { it.isClosed }
            if (open.isEmpty()) item(key = "empty") { EmptyState(R.drawable.ic_square_check_big, "All done", "You have no open tasks.") }
            section(null, open, now, onTask)
            section("Completed and cancelled", done, now, onTask)
        } else {
            if (others.isEmpty()) item(key = "empty") { EmptyState(R.drawable.ic_square_check_big, "No public tasks", "Tasks that everybody can see appear here.") }
            section(null, others, now, onTask)
        }
    }
}

private fun LazyListScope.section(title: String?, tasks: List<Task>, now: Instant, onTask: (String) -> Unit) {
    if (tasks.isEmpty()) return
    if (title != null) item(key = title) { SectionTitle(title) }
    items(tasks, key = { it.id }) { task ->
        SevaCard(Modifier.animateItem(), { onTask(task.id) }) {
            Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(12.dp), Alignment.Top) {
                Text(task.title, Modifier.weight(1f), style = MaterialTheme.typography.titleMedium)
                TaskPill(task)
            }
            TaskFacts(task, now)
        }
    }
}

@Composable
private fun TaskPill(task: Task) = when (task.status) {
    "assigned" -> Pill("Assigned", Tone.Info)
    "in_progress" -> Pill("In progress", Tone.Warning)
    "pending_verification" -> Pill("In review", Tone.Info)
    "completed" -> Pill("Completed", Tone.Good)
    "cancelled" -> Pill("Cancelled", Tone.Bad)
    else -> Pill(task.status)
}

@Composable
private fun TaskFacts(task: Task, now: Instant) {
    parseInstant(task.deadline)?.let {
        val late = it < now && task.status in setOf("assigned", "in_progress")
        IconLine(R.drawable.ic_calendar, (if (late) "Overdue since " else "Due ") + it.dayAndTimeText())
    }
    task.hours?.takeIf { it > 0 }?.let { IconLine(R.drawable.ic_award, hoursLabel(it)) }
}

@Composable
fun TaskSheet(task: Task, isMine: Boolean, model: VolunteerViewModel, message: String?, onClose: () -> Unit) {
    var remarks by rememberSaveable(task.id) { mutableStateOf(task.volunteerRemarks.orEmpty()) }
    Sheet(
        message, onClose,
        actions = {
            if (isMine && task.status == "assigned") SevaButton("Start Task", busy = model.busy) { model.updateTask(task.id, "in_progress", remarks) }
            if (isMine && task.status == "in_progress") SevaButton("Submit for Review", busy = model.busy) { model.updateTask(task.id, "pending_verification", remarks) }
        },
    ) {
        Row { TaskPill(task) }
        Text(task.title, style = MaterialTheme.typography.headlineSmall)
        task.eventTitle?.let { Text("For the event $it", style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant) }
        TaskFacts(task, rememberNow())
        task.description?.takeIf { it.isNotBlank() }?.let { TextBlock("About this task", it) }
        task.adminRemarks?.takeIf { it.isNotBlank() }?.let { TextBlock("Coordinator's remarks", it) }
        if (isMine && task.status == "in_progress") SevaField(
            "What did you do?", remarks, { remarks = it.take(MAX_REMARKS) }, minLines = 4,
            placeholder = "Links to your work, or notes for the coordinator",
        )
        else if (isMine) task.volunteerRemarks?.takeIf { it.isNotBlank() }?.let { TextBlock("Your remarks", it) }
    }
}
