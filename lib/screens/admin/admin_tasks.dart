import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/admin_api.dart';
import '../../data/tasks.dart';
import '../../widgets/common.dart';
import '../../widgets/page.dart';
import '../home.dart';
import '../tasks.dart';
import 'task_form.dart';

enum TaskFilter {
  toCheck('To check', TaskStatus.pendingVerification),
  given('To do', TaskStatus.assigned),
  started('Started', TaskStatus.inProgress),
  done('Done', TaskStatus.completed),
  cancelled('Cancelled', TaskStatus.cancelled),
  all('All', null);

  const TaskFilter(this.label, this.status);
  final String label;
  final TaskStatus? status;
}

class AdminTasks extends StatefulWidget {
  const AdminTasks({super.key, required this.filter, required this.onFilter});
  final TaskFilter filter;
  final ValueChanged<TaskFilter> onFilter;

  @override
  State<AdminTasks> createState() => _AdminTasksState();
}

class _AdminTasksState extends State<AdminTasks> {
  static const _more = 50;
  int _limit = _more;

  @override
  Widget build(BuildContext context) {
    final filter = widget.filter, limit = _limit;
    return LoadPage(
      isTab: true,
      title: 'Tasks',
      question: (filter, limit),
      action: RoundButton(Icons.add_rounded, label: 'New task', bright: true, onTap: () => open<void>(context, const TaskForm())),
      load: () => Services.of(context).api.tasks(status: filter.status, limit: limit),
      top: [
        Segments(options: {for (final x in TaskFilter.values) x: x.label}, value: filter, onTap: widget.onFilter),
      ],
      builder: (context, rows) => [
        for (final task in rows.items) TaskRow(task, showPerson: true, onTap: () => open<void>(context, TaskScreen(task.id))),
        if (rows.items.isEmpty) Nothing(filter == TaskFilter.toCheck ? 'Nothing is waiting for you.' : 'Nothing here.'),
        if (rows.total > rows.items.length) AppButton('Show more', kind: ButtonKind.quiet, onTap: () => setState(() => _limit += _more)),
      ],
    );
  }
}
