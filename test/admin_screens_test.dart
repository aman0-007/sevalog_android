// Draws the pages of organisers, like screens_test.dart.
@Tags(['screens'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:humbloo/data/outings.dart';
import 'package:humbloo/screens/admin/admin_outings.dart';
import 'package:humbloo/screens/admin/code_screen.dart';
import 'package:humbloo/screens/admin/members.dart';
import 'package:humbloo/screens/admin/outing_form.dart';
import 'package:humbloo/screens/admin/task_form.dart';
import 'package:humbloo/screens/tasks.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

void main() {
  setUpAll(loadFonts);

  forEveryPhone((kind, start, shot) {
    testWidgets('the tabs of an organiser, $kind', (tester) async {
      await start(tester, adminServer());
      await shot(tester, '60-admin-home');
      await tester.drag(find.text('Hi Asha!'), const Offset(0, -800));
      await shot(tester, '61-admin-home-more');
      await tester.tap(find.byIcon(Icons.event_outlined));
      await shot(tester, '62-admin-outings');
      await tester.tap(find.byIcon(Icons.task_alt_outlined));
      await shot(tester, '63-admin-tasks');
      await tester.tap(find.byIcon(Icons.groups_outlined));
      await shot(tester, '64-admin-people');
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await shot(tester, '65-admin-you');
    });

    testWidgets('an outing for its organiser, $kind', (tester) async {
      final fake = adminServer();
      await start(tester, fake);
      await tester.show(const AdminOutingScreen('e1'));
      await shot(tester, '70-admin-outing');
      await tester.drag(find.text('Beach cleaning at Juhu').last, const Offset(0, -620));
      await shot(tester, '71-admin-roster');
      await tester.ensureVisible(find.text('Zoya Nair'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zoya Nair'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Present'));
      await shot(tester, '72-admin-attendance');
      await tester.show(const AdminOutingScreen('e4'));
      await shot(tester, '73-admin-to-close');
      await tester.show(const AdminOutingScreen('e3'));
      await shot(tester, '74-admin-draft');
      await tester.show(CodeScreen(Event(event('e1', 'Beach cleaning at Juhu', const Duration(minutes: -40)))));
      await shot(tester, '75-admin-code');
      await tester.stop();
    });

    testWidgets('forms of an organiser, $kind', (tester) async {
      await start(tester, adminServer());
      await tester.show(const OutingForm());
      await tester.tap(find.text('Save the draft'));
      await shot(tester, '80-outing-form');
      await tester.show(OutingForm(event: Event(event('e2', 'Reading with children', const Duration(days: 6)))));
      await shot(tester, '81-outing-change');
      await tester.show(const TaskForm(person: (id: 'u2', name: 'Ravi Kulkarni')));
      await shot(tester, '82-task-form');
      await tester.tap(find.text('Ravi Kulkarni'));
      await shot(tester, '83-choose-person');
    });

    testWidgets('a person and a task, $kind', (tester) async {
      await start(tester, adminServer());
      await tester.show(const MemberScreen('u2'));
      await shot(tester, '84-member');
      await tester.show(const TaskScreen('t1'));
      await shot(tester, '85-task-to-check');
      await tester.tap(find.text('Check the work'));
      await shot(tester, '86-task-check');
    });
  });
}
