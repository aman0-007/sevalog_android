import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/admin_api.dart';
import '../../data/api.dart';
import '../../data/member_api.dart';
import '../../data/models.dart';
import '../../data/outings.dart';
import '../../data/tasks.dart';
import '../../widgets/common.dart';
import '../../widgets/form.dart';
import '../../widgets/page.dart';
import '../home.dart';
import 'outing_form.dart';

typedef Named = ({String id, String name});

/// Gives somebody a task, or changes one.
class TaskForm extends StatefulWidget {
  const TaskForm({super.key, this.task, this.event, this.person});
  final SevaTask? task;
  final Event? event;
  final Named? person;

  @override
  State<TaskForm> createState() => _TaskFormState();
}

class _TaskFormState extends State<TaskForm> with ServerForm {
  late Named? _person = switch (widget.task) {
    final task? => (id: task.assigneeId, name: task.assignee),
    _ => widget.person,
  };
  late Named? _event = switch ((widget.task, widget.event)) {
    (SevaTask(:final eventId?, :final eventTitle), _) => (id: eventId, name: eventTitle ?? 'An outing'),
    (_, final event?) => (id: event.id, name: event.title),
    _ => null,
  };
  late DateTime? _deadline = widget.task?.deadline;
  late bool _public = widget.task?.isPublic ?? false;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    text('title', task?.title ?? '');
    text('description', task?.description ?? '');
    text('hours_awarded', task == null || task.hours == 0 ? '' : hoursText(task.hours));
  }

  Future<void> _save() async {
    final api = Services.of(context).api, navigator = Navigator.of(context), messenger = ScaffoldMessenger.of(context);
    final task = widget.task, typed = value('hours_awarded').replaceAll(',', '.');
    final hours = typed.isEmpty ? 0.0 : double.tryParse(typed);
    final saved = await submit(
      {
        'title': value('title').isEmpty ? 'Please give it a name.' : null,
        'assigned_to': _person == null ? 'Please choose somebody.' : null,
        'hours_awarded': hours == null || hours < 0 || hours > 500 ? 'Please enter hours from 0 to 500.' : null,
        'deadline': _deadline != null && _deadline != task?.deadline && _deadline!.isBefore(DateTime.now()) ? 'This is in the past.' : null,
      },
      () => api.saveTask({
        'title': value('title'),
        'description': value('description'),
        'assigned_to': _person!.id,
        'event_id': _event?.id,
        'deadline': _deadline?.toIso8601String(),
        'is_public': _public,
        'hours_awarded': hours,
      }, id: task?.id),
    );
    if (saved) {
      say(messenger, task == null ? 'The task is given to ${_person!.name}.' : 'Saved.');
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Once somebody has started, the task stays with them
    final canReassign = widget.task == null || widget.task!.status == TaskStatus.assigned;
    return FormPage(
      scroll: scroll,
      header: const Align(alignment: Alignment.centerLeft, child: BackArrow()),
      footer: AppButton(widget.task == null ? 'Give the task' : 'Save', busy: busy, onTap: _save),
      children: [
        PageTitle(widget.task == null ? 'New task' : 'Change the task'),
        const SizedBox(height: 20),
        ?problemNotice,
        field('title', 'What is to do?', hint: 'Design the poster'),
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: PickerField(
            label: 'Who does it?',
            value: _person?.name,
            hint: 'Choose somebody',
            icon: Icons.person_search_outlined,
            error: errors['assigned_to'],
            help: canReassign ? null : 'The work has started, so it stays with this person.',
            onTap: !canReassign
                ? () {}
                : () async {
                    FocusScope.of(context).unfocus();
                    final picked = await open<Named>(context, const _ChoosePerson());
                    if (picked != null && mounted) {
                      setState(() => _person = picked);
                      clearError('assigned_to');
                    }
                  },
          ),
        ),
        field('description', 'More about it (optional)', lines: 4, maxLength: 5000),
        field(
          'hours_awarded',
          'Hours of seva',
          hint: '0',
          help: 'You can change them when you check the work.',
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          maxLength: 6,
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: PickerField(
            label: 'Until when? (optional)',
            value: _deadline == null ? null : momentText(_deadline!),
            hint: 'No end',
            error: errors['deadline'],
            onTap: () async {
              FocusScope.of(context).unfocus();
              final picked = await pickMoment(context, _deadline);
              if (picked != null && mounted) {
                setState(() => _deadline = picked);
                clearError('deadline');
              }
            },
            onClear: () => setState(() => _deadline = null),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: PickerField(
            label: 'For an outing? (optional)',
            value: _event?.name,
            hint: 'No',
            icon: Icons.event_rounded,
            onTap: () async {
              FocusScope.of(context).unfocus();
              final picked = await open<Named>(context, const _ChooseOuting());
              if (picked != null && mounted) setState(() => _event = picked);
            },
            onClear: () => setState(() => _event = null),
          ),
        ),
        Choices(
          label: 'Who can see it?',
          options: const ['Only this person', 'Everybody'],
          chosen: {_public ? 'Everybody' : 'Only this person'},
          onTap: (x) => setState(() => _public = x == 'Everybody'),
        ),
      ],
    );
  }
}

class _ChoosePerson extends StatefulWidget {
  const _ChoosePerson();

  @override
  State<_ChoosePerson> createState() => _ChoosePersonState();
}

class _ChoosePersonState extends State<_ChoosePerson> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final api = Services.of(context).api, search = _search;
    return LoadPage(
      title: 'Who does it?',
      question: search,
      top: [SearchField(label: 'Name, email or number', onSearch: (x) => setState(() => _search = x))],
      load: () async {
        final (members, organisers) = await both(api.members(search: search, status: 'active'), api.organisers());
        final words = search.toLowerCase();
        return (members: members.items, organisers: organisers.where((x) => x.name.toLowerCase().contains(words)).toList());
      },
      builder: (context, found) => [
        for (final x in found.members)
          CardRow(
            title: x.name,
            lines: [x.city],
            trailing: Text('${hoursText(x.hours)} h', style: Theme.of(context).textTheme.bodySmall),
            onTap: () => Navigator.pop<Named>(context, (id: x.id, name: x.name)),
          ),
        if (found.organisers.isNotEmpty) ...[
          const Heading('Organisers'),
          for (final x in found.organisers)
            CardRow(title: x.id == api.sessions.userId ? '${x.name} (you)' : x.name, onTap: () => Navigator.pop<Named>(context, x)),
        ],
        if (found.members.isEmpty && found.organisers.isEmpty) const Nothing('Nobody found.'),
      ],
    );
  }
}

class _ChooseOuting extends StatefulWidget {
  const _ChooseOuting();

  @override
  State<_ChooseOuting> createState() => _ChooseOutingState();
}

class _ChooseOutingState extends State<_ChooseOuting> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final search = _search;
    return LoadPage(
      title: 'Which outing?',
      question: search,
      top: [SearchField(label: 'Search', onSearch: (x) => setState(() => _search = x))],
      load: () => Services.of(context).api.events(search: search),
      builder: (context, rows) => [
        for (final x in rows.items)
          CardRow(title: x.title, lines: [weekdayText(x.date)], onTap: () => Navigator.pop<Named>(context, (id: x.id, name: x.title))),
        if (rows.items.isEmpty) const Nothing('Nothing found.'),
      ],
    );
  }
}
