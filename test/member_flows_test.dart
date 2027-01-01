import 'package:flutter_test/flutter_test.dart';
import 'package:humbloo/data/models.dart';
import 'package:humbloo/screens/change_password.dart';
import 'package:humbloo/screens/my_details.dart';
import 'package:humbloo/screens/outings.dart';
import 'package:humbloo/screens/scan.dart';
import 'package:humbloo/screens/tasks.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

void main() {
  testWidgets('signing up for an outing loads the page again', (tester) async {
    phone(tester);
    final fake = memberServer()..answers['/volunteer/events/e2/register'] = (_) => ok({'status': 'registered'});
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    await tester.show(const OutingScreen('e2'));
    final before = fake.paths.where((x) => x == 'GET /volunteer/events').length;
    await tester.tap(find.text('I’m in'));
    await tester.pumpAndSettle();
    expect(fake.paths, contains('POST /volunteer/events/e2/register'));
    expect(fake.paths.where((x) => x == 'GET /volunteer/events').length, greaterThan(before));
  });

  testWidgets('a refused sign-up says why', (tester) async {
    phone(tester);
    final fake = memberServer()
      ..answers['/volunteer/events/e2/register'] = (_) => (409, {'success': false, 'message': 'Registration is closed.'});
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    await tester.show(const OutingScreen('e2'));
    await tester.tap(find.text('I’m in'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Registration is closed.'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('the camera sends a code once, and an old code can be scanned again', (tester) async {
    phone(tester);
    final fake = memberServer()
      ..answers['/volunteer/events/check-out'] = (_) => (400, {'success': false, 'message': 'This code is too old.'});
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    late ValueChanged<String> camera;
    await tester.show(
      ScanScreen(
        camera: (onCode) {
          camera = onCode;
          return const SizedBox();
        },
      ),
    );
    final code = qrToken('checkout');
    camera(code);
    camera(code);
    await tester.pumpAndSettle();
    expect(fake.paths.where((x) => x == 'POST /volunteer/events/check-out'), hasLength(1));
    expect(find.text('This code is too old.'), findsOneWidget);

    fake.answers['/volunteer/events/check-out'] = (_) => ok({'hours_logged': '2.50'});
    camera('${code}2');
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.textContaining('2.5'), findsOneWidget);
  });

  testWidgets('a finished task is sent for checking with a note', (tester) async {
    phone(tester);
    Json? sent;
    final fake = memberServer();
    fake.answers['/volunteer/tasks/t2/progress'] = (body) {
      sent = body;
      return ok({});
    };
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    await tester.show(const TaskScreen('t2'));
    await tester.tap(find.text('It’s done'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Forty pairs');
    await tester.tap(find.text('Send it for checking'));
    await tester.pumpAndSettle();
    expect(sent, {'status': 'pending_verification', 'volunteer_remarks': 'Forty pairs'});
  });

  testWidgets('own details are saved, and empty fields are cleared', (tester) async {
    phone(tester);
    Json? sent;
    final fake = memberServer();
    fake.answers['PUT /volunteer/profile'] = (body) {
      sent = body;
      return ok(profile);
    };
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    await tester.show(const MyDetailsScreen());
    await tester.enterText(field('First name'), 'Ashaa');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(sent, containsPair('firstName', 'Ashaa'));
    expect(sent, containsPair('dateOfBirth', '2006-03-15'));
    expect(sent, containsPair('medicalConditions', ''));
  });

  testWidgets('a new password keeps this phone signed in', (tester) async {
    phone(tester);
    final fake = memberServer()..answers['/auth/change-password'] = (_) => ok({'token': 't2'});
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    await tester.show(const ChangePasswordScreen());
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'the old password');
    await tester.enterText(fields.at(1), 'a new long password');
    await tester.enterText(fields.at(2), 'a new long password');
    await tester.tap(find.text('Change password').last);
    await tester.pumpAndSettle();
    expect(fake.sessions.value?.token, 't2');
  });
}
