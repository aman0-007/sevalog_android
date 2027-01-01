import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/admin_api.dart';
import '../data/member_api.dart';
import '../data/models.dart';
import '../data/tasks.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/outing_parts.dart';
import '../widgets/page.dart';
import 'admin/task_form.dart';
import 'home.dart';

Color? taskColor(TaskStatus status) => switch (status) {
  TaskStatus.completed => Brand.mint,
  TaskStatus.pendingVerification => Brand.sand,
  TaskStatus.inProgress => Brand.sky,
  TaskStatus.cancelled => Brand.peach,
  TaskStatus.assigned => null,
};

class TaskRow extends StatelessWidget {
  const TaskRow(this.task, {super.key, required this.onTap, this.showPerson = false});
  final SevaTask task;
  final VoidCallback onTap;
  final bool showPerson;

  @override
  Widget build(BuildContext context) {
    final deadline = task.deadline, late = task.isLate(DateTime.now());
    return CardRow(
      title: task.title,
      lines: [
        if (showPerson) task.assignee,
        if (deadline != null && !task.status.isClosed) '${late ? 'Was due' : 'Until'} ${momentText(deadline)}',
      ],
      below: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          Tag(task.status.label, color: taskColor(task.status)),
          if (late) const Tag('Late', color: Brand.peach),
          if (task.hours > 0) Tag('${hoursText(task.hours)} h'),
        ],
      ),
      onTap: onTap,
    );
  }
}

/// The tasks of a member, and those that everybody may see. Organisers see their own.
class MyTasksScreen extends StatelessWidget {
  const MyTasksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final api = Services.of(context).api, me = api.sessions.userId;
    final isAdmin = api.sessions.value?.user.isAdmin ?? false;
    return LoadPage(
      title: 'My tasks',
      load: () async => isAdmin ? (await api.tasks(assignedTo: me, limit: 200)).items : await api.myTasks(),
      builder: (context, tasks) {
        final mine = tasks.where((x) => x.assigneeId == me);
        final parts = {
          'To do': mine.where((x) => !x.status.isClosed),
          'Finished': mine.where((x) => x.status.isClosed),
          'What others do': tasks.where((x) => x.assigneeId != me),
        }..removeWhere((_, list) => list.isEmpty);
        return [
          for (final (i, MapEntry(:key, :value)) in parts.entries.indexed) ...[
            Heading(key, first: i == 0),
            for (final task in value)
              TaskRow(task, showPerson: task.assigneeId != me, onTap: () => open<void>(context, TaskScreen(task.id))),
          ],
          if (parts.isEmpty) const Nothing('No tasks for you. When an organiser gives you one, it shows up here.'),
        ];
      },
    );
  }
}

/// One task. Its person reports progress, the organiser who gave it checks it.
class TaskScreen extends StatelessWidget {
  const TaskScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final api = Services.of(context).api, me = api.sessions.userId;
    final isAdmin = api.sessions.value?.user.isAdmin ?? false;
    return LoadPage(
      load: () => isAdmin ? api.task(id) : api.myTask(id),
      builder: (context, task) {
        final deadline = task.deadline;
        return [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Tag(task.status.label, color: taskColor(task.status)),
              if (task.isLate(DateTime.now())) const Tag('Late', color: Brand.peach),
              if (isAdmin) Tag(task.isPublic ? 'Everybody can see it' : 'Private'),
            ],
          ),
          const SizedBox(height: 12),
          PageTitle(task.title),
          const SizedBox(height: 18),
          if (task.reviewRemarks != null) ...[
            Notice(task.reviewRemarks!, icon: Icons.chat_bubble_outline_rounded),
            const SizedBox(height: 14),
          ],
          Facts([
            Fact(
              Icons.person_outline_rounded,
              task.assigneeId == me ? 'You' : task.assignee,
              task.creator == null ? null : 'Given by ${task.creator}',
            ),
            if (deadline != null) Fact(Icons.timer_outlined, 'Until ${momentText(deadline)}', null),
            Fact(
              Icons.volunteer_activism_outlined,
              task.hours == 0 ? 'No hours planned' : '${hoursText(task.hours)} ${task.hours == 1 ? 'hour' : 'hours'} of seva',
              task.status == TaskStatus.completed ? 'Counted' : 'Counted when it is checked',
            ),
            if (task.eventTitle != null) Fact(Icons.event_rounded, task.eventTitle!, null),
          ]),
          if (task.description != null) TextBlock('What to do', task.description!),
          if (task.workRemarks != null)
            TextBlock(task.assigneeId == me ? 'What you wrote' : 'What ${task.assignee} wrote', task.workRemarks!),
          if (isAdmin && task.canManage) ...[
            const SizedBox(height: 28),
            if (!task.status.isClosed) ...[
              AppButton(
                'Change the task',
                kind: ButtonKind.quiet,
                icon: Icons.edit_outlined,
                onTap: () => open<void>(context, TaskForm(task: task)),
              ),
              const SizedBox(height: 10),
              ActButton(
                'Cancel the task',
                kind: ButtonKind.quiet,
                icon: Icons.block_rounded,
                question: 'Cancel this task?',
                explanation: '${task.assignee} gets no hours for it. This cannot be undone.',
                work: () => api.moveTask(id, TaskStatus.cancelled),
                done: 'The task is cancelled.',
              ),
              const SizedBox(height: 10),
            ],
            ActButton(
              'Delete the task',
              kind: ButtonKind.quiet,
              icon: Icons.delete_outline_rounded,
              question: 'Delete this task?',
              explanation: task.status == TaskStatus.completed
                  ? '${task.assignee} loses the ${hoursText(task.hours)} hours that were counted for it.'
                  : 'It disappears for everybody.',
              work: () async {
                final navigator = Navigator.of(context);
                await api.deleteTask(id);
                navigator.pop();
              },
              done: 'The task is deleted.',
            ),
          ] else if (isAdmin && task.assigneeId != me) ...[
            const SizedBox(height: 18),
            Notice('Only ${task.creator ?? 'the organiser who gave it'} can change and check this task.'),
          ],
          if (task.timeline.isNotEmpty) HistoryList(task.timeline),
        ];
      },
      footer: (context, task) {
        if (task.status.isClosed) return null;
        final buttons = [
          if (task.assigneeId == me) ...[
            if (task.status == TaskStatus.assigned)
              ActButton(
                'I’m starting',
                kind: ButtonKind.quiet,
                work: () => api.reportProgress(id, TaskStatus.inProgress, null),
                done: 'Good luck!',
              ),
            if (task.status != TaskStatus.pendingVerification)
              AppButton('It’s done', kind: ButtonKind.accent, onTap: () => openSheet<void>(context, _DoneSheet(task))),
          ],
          if (isAdmin && task.canManage && task.status == TaskStatus.pendingVerification)
            AppButton('Check the work', kind: ButtonKind.accent, onTap: () => openSheet<void>(context, _CheckSheet(task))),
        ];
        return buttons.isEmpty ? null : Column(mainAxisSize: MainAxisSize.min, spacing: 10, children: buttons);
      },
    );
  }
}

/// The person who did the work says so.
class _DoneSheet extends StatefulWidget {
  const _DoneSheet(this.task);
  final SevaTask task;

  @override
  State<_DoneSheet> createState() => _DoneSheetState();
}

class _DoneSheetState extends State<_DoneSheet> {
  late final _words = TextEditingController(text: widget.task.workRemarks);

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const PageTitle('Well done!'),
      const SizedBox(height: 18),
      AppField(
        label: 'Anything to tell the organiser?',
        controller: _words,
        hint: 'For example a link to your work',
        lines: 3,
        maxLength: 2000,
        capitals: TextCapitalization.sentences,
      ),
      const SizedBox(height: 20),
      ActButton(
        'Send it for checking',
        work: () async {
          final navigator = Navigator.of(context), words = _words.text.trim();
          await Services.of(context).api.reportProgress(widget.task.id, TaskStatus.pendingVerification, words);
          navigator.pop();
        },
        done: 'Sent. Your hours count when it is checked.',
      ),
    ],
  );
}

/// The organiser accepts the work or sends it back.
class _CheckSheet extends StatefulWidget {
  const _CheckSheet(this.task);
  final SevaTask task;

  @override
  State<_CheckSheet> createState() => _CheckSheetState();
}

class _CheckSheetState extends State<_CheckSheet> {
  late final _hours = TextEditingController(text: hoursText(widget.task.hours));
  final _words = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _hours.dispose();
    _words.dispose();
    super.dispose();
  }

  Future<void> _close(TaskStatus status, {double? hours}) async {
    final navigator = Navigator.of(context), words = _words.text.trim();
    await Services.of(context).api.moveTask(widget.task.id, status, remarks: words.isEmpty ? null : words, hours: hours);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 18,
    children: [
      const PageTitle('Check the work'),
      if (widget.task.workRemarks != null) Notice(widget.task.workRemarks!, icon: Icons.chat_bubble_outline_rounded),
      AppField(
        label: 'Hours that count',
        controller: _hours,
        error: _error,
        keyboard: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() => _error = null),
      ),
      AppField(
        label: 'A word to ${widget.task.assignee} (optional)',
        controller: _words,
        lines: 2,
        maxLength: 2000,
        capitals: TextCapitalization.sentences,
      ),
      AppButton(
        'Accept it',
        kind: ButtonKind.accent,
        onTap: () async {
          final hours = double.tryParse(_hours.text.trim().replaceAll(',', '.'));
          if (hours == null || hours < 0 || hours > 500) {
            setState(() => _error = 'Please enter hours from 0 to 500.');
            return;
          }
          await act(context, () => _close(TaskStatus.completed, hours: hours), done: 'Accepted. The hours count now.');
        },
      ),
      ActButton('Send it back', kind: ButtonKind.quiet, work: () => _close(TaskStatus.inProgress), done: 'Sent back.'),
    ],
  );
}
