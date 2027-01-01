import 'package:flutter_test/flutter_test.dart';
import 'package:humbloo/data/models.dart';
import 'package:humbloo/data/outings.dart';
import 'package:humbloo/screens/admin/admin_outings.dart';
import 'package:humbloo/screens/admin/code_screen.dart';
import 'package:humbloo/screens/admin/members.dart';
import 'package:humbloo/screens/admin/outing_form.dart';
import 'package:humbloo/screens/admin/task_form.dart';
import 'package:humbloo/screens/tasks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'fixtures.dart';
import 'support.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  final button = find.text(text).last;
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  late FakeServer fake;
  final sent = <String, Json>{};

  /// Remembers what was sent to an address.
  void listen(String path, [Object? answer]) => fake.answers[path] = (body) {
    sent[path] = body;
    return ok(answer);
  };

  Future<void> begin(WidgetTester tester, {String? level}) async {
    phone(tester);
    sent.clear();
    fake = adminServer(level: level);
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
  }

  testWidgets('the first page leads to what needs to be done', (tester) async {
    await begin(tester);
    await tapText(tester, '2 drafts');
    expect(fake.requests.last.url.queryParameters['status'], 'draft');
    expect(find.text('Painting the school wall'), findsOneWidget);
  });

  testWidgets('a draft is published only after a question', (tester) async {
    await begin(tester);
    listen('/admin/events/e3/publish');
    await tester.show(const AdminOutingScreen('e3'));
    await tapText(tester, 'Publish it');
    expect(sent, isEmpty);
    await tapText(tester, 'Publish it');
    expect(sent, contains('/admin/events/e3/publish'));
  });

  testWidgets('the actions fit the state of the outing', (tester) async {
    await begin(tester);
    await tester.show(const AdminOutingScreen('e2')); // next week
    expect(find.text('Show the code'), findsNothing);
    expect(find.text('Close it'), findsNothing);
    await tester.show(const AdminOutingScreen('e1')); // running
    expect(find.text('Show the code'), findsOneWidget);
    expect(find.text('Close it'), findsNothing);
    await tester.show(const AdminOutingScreen('e4')); // over
    expect(find.text('Close it'), findsWidgets);
  });

  testWidgets('a similar outing starts without a day, and is saved as a draft', (tester) async {
    await begin(tester);
    await tester.show(OutingForm(event: Event(event('e2', 'Reading with children', const Duration(days: 6))), isCopy: true));
    await tapText(tester, 'Save the draft');
    expect(find.text('Please choose the day.'), findsOneWidget);

    await tester.ensureVisible(find.text('Choose a day'));
    await tester.tap(find.text('Choose a day'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    listen('POST /admin/events', event('e3', 'Reading with children', const Duration(days: 30), status: 'draft'));
    await tapText(tester, 'Save the draft');
    final body = sent['POST /admin/events']!;
    expect(body['event_date'], endsWith('-15'));
    expect(body, containsPair('volunteers_needed', 20));
    expect(body, containsPair('google_maps_link', null));
    expect(find.byType(AdminOutingScreen), findsOneWidget);
  });

  testWidgets('a field that the server refuses is marked', (tester) async {
    await begin(tester);
    fake.answers['PUT /admin/events/e2'] = (_) => (
      400,
      {
        'success': false,
        'code': 'VALIDATION_ERROR',
        'message': 'Not valid',
        'errors': [
          {'field': 'title', 'message': 'This name is too long.'},
        ],
      },
    );
    await tester.show(OutingForm(event: Event(event('e2', 'Reading with children', const Duration(days: 6)))));
    await tapText(tester, 'Save');
    expect(find.text('This name is too long.'), findsWidgets);
  });

  testWidgets('attendance: only changes are sent', (tester) async {
    await begin(tester);
    listen('/admin/events/e1/attendance/au3');
    await tester.show(const AdminOutingScreen('e1'));
    await tapText(tester, 'Zoya Nair');
    await tester.tap(find.text('Present'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '30');
    await tapText(tester, 'Save');
    expect(find.text('Please enter hours from 0 to 24.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '2,5');
    await tapText(tester, 'Save');
    expect(sent.values.single, {'status': 'present', 'hours_logged': 2.5});
  });

  testWidgets('the code is renewed before it gets too old, and disappears without a connection', (tester) async {
    await begin(tester);
    await tester.show(CodeScreen(Event(event('e1', 'Beach cleaning', const Duration(minutes: -40)))));
    int asked() => fake.paths.where((x) => x.endsWith('/qr-token')).length;
    expect(asked(), 1);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('1 of 3 are here'), findsOneWidget);
    await tester.pump(const Duration(seconds: 26));
    await tester.pump();
    expect(asked(), 2);

    fake.offline = true;
    await tester.pump(const Duration(seconds: 26));
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    expect(find.byType(QrImageView), findsNothing);
    fake.offline = false;
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    expect(find.byType(QrImageView), findsOneWidget);
    await tester.stop();
  });

  testWidgets('a task is given to somebody', (tester) async {
    await begin(tester);
    listen('POST /admin/tasks');
    await tester.show(const TaskForm());
    await tapText(tester, 'Give the task');
    expect(find.text('Please choose somebody.'), findsOneWidget);
    await tester.enterText(field('What is to do?'), 'Buy soap');
    await tapText(tester, 'Choose somebody');
    await tapText(tester, 'Zoya Nair');
    await tester.enterText(field('Hours of seva'), '1.5');
    await tapText(tester, 'Give the task');
    expect(sent['POST /admin/tasks'], {
      'title': 'Buy soap',
      'description': '',
      'assigned_to': 'u3',
      'event_id': null,
      'deadline': null,
      'is_public': false,
      'hours_awarded': 1.5,
    });
  });

  testWidgets('work is accepted with the hours that count', (tester) async {
    await begin(tester);
    listen('/admin/tasks/t1/status');
    await tester.show(const TaskScreen('t1'));
    await tapText(tester, 'Check the work');
    await tester.enterText(find.byType(TextField).first, '4');
    await tapText(tester, 'Accept it');
    expect(sent.values.single, containsPair('status', 'completed'));
    expect(sent.values.single, containsPair('hours_awarded', 4));
  });

  testWidgets('coordinators cannot change or switch off accounts', (tester) async {
    await begin(tester, level: 'coordinator');
    await tester.show(const MemberScreen('u2'));
    await tester.drag(find.text('Ravi Kulkarni').last, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.text('Give a task'), findsOneWidget);
    expect(find.text('Switch the account off'), findsNothing);
    expect(find.text('Change name or contact'), findsNothing);
  });

  testWidgets('a full admin switches an account off', (tester) async {
    await begin(tester);
    listen('DELETE /admin/volunteers/u2');
    await tester.show(const MemberScreen('u2'));
    await tapText(tester, 'Switch the account off');
    await tapText(tester, 'Switch the account off');
    expect(sent, contains('DELETE /admin/volunteers/u2'));
  });
}
