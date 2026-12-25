package tech.sai9.sevalog.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyListScope
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.CalendarMonth
import androidx.compose.material.icons.outlined.Schedule
import androidx.compose.material3.Button
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import tech.sai9.sevalog.data.Task
import tech.sai9.sevalog.data.User
import tech.sai9.sevalog.data.parseInstant
import java.time.Instant

private const val MAX_REMARKS = 2000

@Composable
fun TasksScreen(user: User, model: VolunteerViewModel, onTask: (String) -> Unit, modifier: Modifier = Modifier) {
    val now = rememberNow()
    LoadedList(model.tasks, modifier) { tasks ->
        val (mine, others) = tasks.partition { it.assignedTo == user.userId }
        val (done, open) = mine.partition { it.isClosed }
        if (open.isEmpty()) emptyMessage("You have no open tasks.")
        section("My tasks", open, now, onTask)
        section("Public tasks", others, now, onTask)
        section("Finished", done, now, onTask)
    }
}

private fun LazyListScope.section(title: String, tasks: List<Task>, now: Instant, onTask: (String) -> Unit) {
    if (tasks.isEmpty()) return
    item(key = title) { SectionTitle(title) }
    items(tasks, key = { it.id }) { task ->
        SevaCard(onClick = { onTask(task.id) }) {
            Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(12.dp), Alignment.Top) {
                Text(task.title, Modifier.weight(1f), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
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
        IconLine(Icons.Outlined.CalendarMonth, (if (late) "Overdue since " else "Due ") + it.dayAndTimeText())
    }
    task.hours?.takeIf { it > 0 }?.let { IconLine(Icons.Outlined.Schedule, hoursLabel(it)) }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TaskSheet(task: Task, isMine: Boolean, model: VolunteerViewModel, onClose: () -> Unit) {
    ModalBottomSheet(onClose, sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)) { TaskDetails(task, isMine, model) }
}

@Composable
fun TaskDetails(task: Task, isMine: Boolean, model: VolunteerViewModel) {
    var remarks by rememberSaveable(task.id) { mutableStateOf(task.volunteerRemarks.orEmpty()) }
    Column(
        Modifier.verticalScroll(rememberScrollState()).padding(horizontal = 24.dp).padding(bottom = 24.dp).navigationBarsPadding().imePadding(),
        Arrangement.spacedBy(12.dp),
    ) {
        TaskPill(task)
        Text(task.title, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold)
        task.eventTitle?.let { Text("For the event $it", color = MaterialTheme.colorScheme.onSurfaceVariant) }
        TaskFacts(task, rememberNow())
        task.description?.takeIf { it.isNotBlank() }?.let { Text(it) }
        task.adminRemarks?.takeIf { it.isNotBlank() }?.let { Remarks("Coordinator's remarks", it) }

        val wide = Modifier.fillMaxWidth()
        when {
            isMine && task.status == "assigned" ->
                Button({ model.updateTask(task.id, "in_progress", remarks) }, wide, enabled = !model.busy) { Text("Start Task") }
            isMine && task.status == "in_progress" -> {
                OutlinedTextField(
                    remarks, { remarks = it.take(MAX_REMARKS) }, wide,
                    label = { Text("What did you do?") }, minLines = 3,
                    supportingText = { Text("Add links to your work or notes for the coordinator") },
                )
                Button({ model.updateTask(task.id, "pending_verification", remarks) }, wide, enabled = !model.busy) { Text("Submit for Review") }
            }
            isMine -> task.volunteerRemarks?.takeIf { it.isNotBlank() }?.let { Remarks("Your remarks", it) }
        }
    }
}

@Composable
private fun Remarks(title: String, text: String) = SevaCard {
    Text(title, style = MaterialTheme.typography.labelLarge)
    Text(text)
}
