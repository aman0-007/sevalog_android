import 'package:material_ui/material_ui.dart';

import '../profile.dart';
import '../shell.dart';
import 'admin_home.dart';
import 'admin_outings.dart';
import 'admin_tasks.dart';
import 'members.dart';

/// The app for organisers.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _tab = 0;

  /// The list that a button on the first page asked for.
  OutingFilter _outings = OutingFilter.open;
  TaskFilter _tasks = TaskFilter.toCheck;

  void _show(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) => TabFrame(
    tab: _tab,
    onTab: _show,
    tabs: [
      (
        'Home',
        Icons.home_outlined,
        Icons.home_rounded,
        AdminHome(
          onOutings: (filter) {
            _outings = filter;
            _show(1);
          },
          onTasks: () {
            _tasks = TaskFilter.toCheck;
            _show(2);
          },
          onMembers: () => _show(3),
        ),
      ),
      ('Outings', Icons.event_outlined, Icons.event_rounded, AdminOutings(filter: _outings, onFilter: (x) => setState(() => _outings = x))),
      ('Tasks', Icons.task_alt_outlined, Icons.task_alt_rounded, AdminTasks(filter: _tasks, onFilter: (x) => setState(() => _tasks = x))),
      ('People', Icons.groups_outlined, Icons.groups_rounded, const MembersTab()),
      ('You', Icons.person_outline_rounded, Icons.person_rounded, const ProfileTab()),
    ],
  );
}
