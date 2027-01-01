// Draws every screen on a usual phone, a small one with large letters, and in the dark.
// The pictures are in test/screens. After a change: flutter test --update-goldens test/screens_test.dart
@Tags(['screens'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:humbloo/app.dart';
import 'package:humbloo/data/honours.dart';
import 'package:humbloo/screens/badges.dart';
import 'package:humbloo/screens/forgot_password.dart';
import 'package:humbloo/screens/login.dart';
import 'package:humbloo/screens/register.dart';
import 'package:humbloo/screens/welcome.dart';
import 'package:humbloo/theme.dart';
import 'package:humbloo/widgets/medal.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  setUpAll(loadFonts);

  for (final (kind, size, text, theme) in [
    ('phone', const Size(390, 844), 1.0, ThemeMode.light),
    ('small', const Size(320, 568), 1.3, ThemeMode.light),
    ('dark', const Size(390, 844), 1.0, ThemeMode.dark),
  ]) {
    Future<void> shot(WidgetTester tester, String name) async {
      await tester.pumpAndSettle();
      await expectLater(find.byType(HumblooApp), matchesGoldenFile('screens/$name-$kind.png'));
    }

    BuildContext page(WidgetTester tester) => tester.element(find.byType(Scaffold).first);

    testWidgets('intro, $kind', (tester) async {
      phone(tester, size: size, text: text);
      await FakeServer().start(tester, introSeen: false, theme: theme);
      await shot(tester, '01-intro');
      for (final x in ['Pick up the bottle', 'Pick up the cup', 'Pick up the bag', 'Pick up the bag']) {
        await tester.ensureVisible(find.bySemanticsLabel(x).first);
        await tester.tap(find.bySemanticsLabel(x).first);
        await tester.pumpAndSettle();
      }
      await shot(tester, '02-intro-clean');
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.bySemanticsLabel('Bring a friend'));
        await tester.pumpAndSettle();
      }
      await shot(tester, '03-intro-friends');
      await tester.tap(find.text('Next'));
      await shot(tester, '04-intro-medal');
      await tester.tap(find.text('Let’s go'));
      await shot(tester, '05-welcome');
    });

    testWidgets('registration, $kind', (tester) async {
      phone(tester, size: size, text: text);
      await FakeServer().start(tester, theme: theme);
      await tester.tap(find.byType(WelcomeScreen), warnIfMissed: false);
      open<void>(page(tester), const RegisterScreen()).ignore();
      await shot(tester, '06-register');
      await tester.tap(find.text('Next'));
      await shot(tester, '07-register-errors');
      for (final (label, value) in [
        ('First name', 'Asha'), ('Last name', 'Rao'), ('Email', 'asha@example.com'), ('Mobile number', '9876543210'), //
      ]) {
        await tester.ensureVisible(find.text(label));
        await tester.enterText(field(label), value);
      }
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      for (final choice in ['Female', 'O+']) {
        await tester.ensureVisible(find.text(choice));
        await tester.tap(find.text(choice));
      }
      await tester.ensureVisible(find.text('Choose a day'));
      await shot(tester, '08-register-about');
      await tester.tap(find.text('Choose a day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('${DateTime.now().year - 20}'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await shot(tester, '09-register-college');
      await tester.ensureVisible(find.text('College'));
      await tester.enterText(field('College'), 'VES College');
      await tester.tap(find.text('Next'));
      await shot(tester, '10-register-emergency');
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Education'));
      await shot(tester, '11-register-last');
    });

    testWidgets('login and forgotten password, $kind', (tester) async {
      phone(tester, size: size, text: text);
      await FakeServer().start(tester, theme: theme);
      open<void>(page(tester), const LoginScreen()).ignore();
      await shot(tester, '12-login');
      await tester.enterText(field('Email'), 'asha@example.com');
      await tester.enterText(field('Password'), 'secret');
      await shot(tester, '13-login-password');
      open<void>(page(tester), const ForgotPasswordScreen(email: 'asha@example.com')).ignore();
      await shot(tester, '14-forgot');
      await tester.tap(find.text('Send me a link'));
      await tester.pump();
      await tester.pump();
      await expectLater(find.byType(HumblooApp), matchesGoldenFile('screens/15-forgot-sent-$kind.png'));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('home and badges, $kind', (tester) async {
      phone(tester, size: size, text: text);
      final fake = FakeServer();
      await fake.start(tester, signedIn: true, theme: theme);
      await shot(tester, '16-home');
      await tester.drag(find.text('Hi Asha!'), const Offset(0, -900));
      await shot(tester, '17-home-end');
      await tester.tap(find.byIcon(Icons.emoji_events_outlined));
      await shot(tester, '18-badges');
      final impact = (await fake.api.dashboard()).dashboard.impact;
      showBadge(page(tester), honours[3], impact).ignore();
      await shot(tester, '19-badge');
      Navigator.pop(page(tester));
      await tester.pumpAndSettle();
      showBadge(page(tester), honours[4], impact).ignore();
      await shot(tester, '20-badge-open');
      Navigator.pop(page(tester));
      await tester.pumpAndSettle();
      open<void>(page(tester), const RanksScreen(hours: 100)).ignore();
      await shot(tester, '21-ranks');
    });

    testWidgets('a new volunteer and the profile, $kind', (tester) async {
      phone(tester, size: size, text: text);
      final fake = FakeServer(verified: false)
        ..answers['/volunteer/dashboard'] = (_) => (200, {'success': true, 'data': <String, dynamic>{}});
      await fake.start(tester, signedIn: true, theme: theme);
      await shot(tester, '22-home-new');
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await shot(tester, '23-you');
    });
  }

  testWidgets('every badge', (tester) async {
    phone(tester, size: const Size(700, 560));
    final fake = FakeServer();
    await fake.start(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(children: [for (final h in honours) Medal(h, earned: true)]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(find.byType(Scaffold), matchesGoldenFile('screens/24-all-badges.png'));
  });
}
