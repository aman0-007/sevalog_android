// Draws the pages behind the login of a member, like screens_test.dart.
@Tags(['screens'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:humbloo/data/people.dart';
import 'package:humbloo/screens/certificates.dart';
import 'package:humbloo/screens/change_password.dart';
import 'package:humbloo/screens/everyone.dart';
import 'package:humbloo/screens/my_details.dart';
import 'package:humbloo/screens/outings.dart';
import 'package:humbloo/screens/scan.dart';
import 'package:humbloo/screens/tasks.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';
import 'support.dart';

void main() {
  setUpAll(loadFonts);

  forEveryPhone((kind, start, shot) {
    testWidgets('outings, $kind', (tester) async {
      await start(tester, memberServer());
      await shot(tester, '30-home-tasks');
      await tester.tap(find.byIcon(Icons.event_outlined));
      await shot(tester, '31-outings');
      await tester.show(const OutingScreen('e2'));
      await shot(tester, '32-outing-open');
      await tester.show(const OutingScreen('e4'));
      await shot(tester, '33-outing-waitlist');
      await tester.show(const OutingScreen('e0'));
      await shot(tester, '34-outing-over');
      late ValueChanged<String> camera;
      await tester.show(
        ScanScreen(
          camera: (onCode) {
            camera = onCode;
            return const SizedBox();
          },
        ),
      );
      camera('something else');
      await shot(tester, '35-scan');
    });

    testWidgets('checked in, $kind', (tester) async {
      final fake = memberServer()..answers['/volunteer/events/check-in'] = (_) => ok({'hours_logged': '0.00'});
      await start(tester, fake);
      late ValueChanged<String> camera;
      await tester.show(
        ScanScreen(
          camera: (onCode) {
            camera = onCode;
            return const SizedBox();
          },
        ),
      );
      camera(qrToken('checkin'));
      await shot(tester, '36-checked-in');
    });

    testWidgets('tasks, $kind', (tester) async {
      await start(tester, memberServer());
      await tester.show(const MyTasksScreen());
      await shot(tester, '40-tasks');
      await tester.show(const TaskScreen('t2'));
      await shot(tester, '41-task');
      await tester.tap(find.text('It’s done'));
      await shot(tester, '42-task-done');
    });

    testWidgets('certificates and everyone, $kind', (tester) async {
      final fake = memberServer();
      await start(tester, fake);
      await tester.show(const CertificatesScreen());
      await shot(tester, '43-certificates');
      final all = await fake.api.send('GET', '/volunteer/certificates');
      for (final (i, x) in (all['data'] as List).indexed) {
        await tester.show(CertificateScreen(Certificate(x as Map<String, dynamic>)));
        await shot(tester, '44-certificate-$i');
      }
      await tester.show(const EveryoneScreen());
      await shot(tester, '45-everyone');
    });

    testWidgets('details and password, $kind', (tester) async {
      await start(tester, memberServer());
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await shot(tester, '46-you');
      await tester.show(const MyDetailsScreen());
      await shot(tester, '47-details');
      await tester.drag(find.text('First name'), const Offset(0, -1100));
      await shot(tester, '48-details-more');
      await tester.show(const ChangePasswordScreen());
      await shot(tester, '49-password');
    });
  });
}
