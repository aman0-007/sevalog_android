import 'package:flutter_test/flutter_test.dart';
import 'package:humbloo/data/models.dart';
import 'package:humbloo/screens/home.dart';
import 'package:humbloo/screens/login.dart';
import 'package:humbloo/screens/register.dart';
import 'package:humbloo/screens/welcome.dart';

import 'support.dart';

void main() {
  testWidgets('the intro can be played, and is shown only once', (tester) async {
    phone(tester);
    final fake = FakeServer();
    await fake.start(tester, introSeen: false);
    expect(find.text('Tap the litter to pick it up'), findsOneWidget);
    for (final x in ['bottle', 'cup']) {
      await tester.tap(find.bySemanticsLabel('Pick up the $x'));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('2 to go'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Bring a friend'));
    await tester.pumpAndSettle();
    expect(find.text('Two of you. Already better.'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Let’s go'));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(fake.settings.introSeen, isTrue);
  });

  testWidgets('logging in opens the home screen, and logging out the first one', (tester) async {
    phone(tester);
    final fake = FakeServer();
    await fake.start(tester);
    await tester.tap(find.text('I have an account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter an email like name@example.com.'), findsOneWidget);
    expect(fake.requests, isEmpty);
    await tester.enterText(field('Email'), ' asha@example.com');
    await tester.enterText(field('Password'), 'secret123 ');
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(fake.body(0), {'email': 'asha@example.com', 'password': 'secret123 '});
    expect(find.text('Hi Asha!'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    expect(fake.requests.last.headers['Authorization'], 'Bearer t1');

    await tester.tap(find.text('You').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out').last);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(fake.vault.values, isEmpty);
  });

  testWidgets('a wrong password is explained', (tester) async {
    phone(tester);
    final fake = FakeServer()
      ..answers['/auth/login'] = (_) => (401, {'success': false, 'code': 'INVALID_CREDENTIALS', 'message': 'Invalid email or password.'});
    await fake.start(tester);
    await tester.tap(find.text('I have an account'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Email'), 'asha@example.com');
    await tester.enterText(field('Password'), 'wrong');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Invalid email or password.'), findsOneWidget);
    fake.offline = true;
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No connection'), findsOneWidget);
  });

  Future<void> next(WidgetTester tester, [String button = 'Next']) async {
    await tester.tap(find.text(button).last);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> register(WidgetTester tester) async {
    await tester.tap(find.text('Join Humbloo'));
    await tester.pumpAndSettle();
    await next(tester);
    expect(find.text('Please enter your first name.'), findsOneWidget);
    await tester.enterText(field('First name'), 'Asha');
    await tester.enterText(field('Last name'), 'Rao');
    await tester.enterText(field('Email'), 'asha@example.com');
    await tester.enterText(field('Mobile number'), '98765 43210');
    await next(tester);
    expect(find.text('Nice to meet you, Asha'), findsOneWidget);
    await next(tester);
    expect(find.text('Please choose your blood group.'), findsOneWidget);
    await tap(tester, 'Choose a day');
    await tester.tap(find.text('${DateTime.now().year - 20}'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tap(tester, 'Female');
    await tap(tester, 'O-');
    await next(tester);
    await tester.enterText(field('College'), 'VES College');
    await next(tester);
    await next(tester);
    await tap(tester, 'Education');
    await tap(tester, 'Hindi');
    await tester.ensureVisible(find.text('Password again'));
    await tester.enterText(field('Choose a password'), 'Seva2027!');
    await tester.enterText(field('Password again'), 'Seva2027');
    await next(tester, 'Join Humbloo');
    expect(find.text('The two passwords are different.'), findsOneWidget);
    await tester.enterText(field('Password again'), 'Seva2027!');
    await next(tester, 'Join Humbloo');
  }

  testWidgets('registration sends what the server expects', (tester) async {
    phone(tester);
    final fake = FakeServer(verified: false);
    await fake.start(tester);
    await register(tester);
    expect(fake.body(0), {
      'firstName': 'Asha',
      'lastName': 'Rao',
      'email': 'asha@example.com',
      'password': 'Seva2027!',
      'phoneNumber': '9876543210',
      'dateOfBirth': '${DateTime.now().year - 20}-01-15',
      'gender': 'Female',
      'bloodGroup': 'O-',
      'collegeName': 'VES College',
      'skills': <String>[],
      'languagesSpoken': ['Hindi'],
      'interestedActivities': ['Education'],
    });
    expect(find.byType(HomeTab), findsOneWidget);
    expect(find.textContaining('Please confirm your email'), findsOneWidget);
  });

  testWidgets('an email that is taken leads to the login', (tester) async {
    phone(tester);
    final fake = FakeServer()
      ..answers['/auth/register'] = (_) => (409, {'success': false, 'code': 'ACCOUNT_EXISTS', 'message': 'This account exists already.'});
    await fake.start(tester);
    await register(tester);
    await tap(tester, 'Log in instead');
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('asha@example.com'), findsOneWidget);
  });

  testWidgets('a field the server refuses opens its step', (tester) async {
    phone(tester);
    final fake = FakeServer()
      ..answers['/auth/register'] = (_) => (
        400,
        {
          'success': false,
          'message': 'Please check the form.',
          'errors': [
            {'field': 'email', 'message': 'This email cannot be used.'},
          ],
        },
      );
    await fake.start(tester);
    await register(tester);
    expect(find.text('Hello! Who are you?'), findsOneWidget);
    expect(find.text('This email cannot be used.'), findsOneWidget);
  });

  testWidgets('back goes one step back in the registration', (tester) async {
    phone(tester);
    await FakeServer().start(tester);
    await tester.tap(find.text('Join Humbloo'));
    await tester.pumpAndSettle();
    await tester.enterText(field('First name'), 'Asha');
    await tester.enterText(field('Last name'), 'Rao');
    await tester.enterText(field('Email'), 'asha@example.com');
    await tester.enterText(field('Mobile number'), '9876543210');
    await next(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Rao'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(RegisterScreen), findsNothing);
  });

  testWidgets('a forgotten password: the link can be asked for again after a minute', (tester) async {
    phone(tester);
    final fake = FakeServer();
    await fake.start(tester);
    await tester.tap(find.text('I have an account'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Email'), 'asha@example.com');
    await tap(tester, 'Forgot password?');
    await tester.tap(find.text('Send me a link'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Check your email'), findsOneWidget);
    expect(fake.body(0), {'email': 'asha@example.com'});
    expect(find.text('Send again in 60 s'), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
    for (var i = 0; i < 31; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.text('Send again'));
    await tester.pump();
    await tester.pump();
    expect(fake.requests.length, 2);
    await tester.tap(find.text('Back to log in'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('badges open, earned or not', (tester) async {
    phone(tester);
    final fake = FakeServer();
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Badges').last);
    await tester.pumpAndSettle();
    expect(find.text('4 of 21 are yours.'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Halfway There!, earned').last);
    await tester.pumpAndSettle();
    expect(find.text('Yours since 20 Nov 2026'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('The Finisher, not earned yet').last);
    await tester.pumpAndSettle();
    expect(find.text('21.5 hours to go'), findsOneWidget);
    expect(find.text('Give 60 hours and complete the programme.'), findsOneWidget);
  });

  testWidgets('without a connection the last numbers are shown', (tester) async {
    phone(tester);
    final fake = FakeServer();
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    fake.offline = true;
    await tester.fling(find.text('Hi Asha!'), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.textContaining('You are offline'), findsOneWidget);
    expect(find.text('38.5'), findsOneWidget);
  });

  testWidgets('a session that ended leads to the first screen', (tester) async {
    phone(tester);
    final fake = FakeServer()..answers['/volunteer/dashboard'] = (_) => (401, {'success': false, 'message': 'expired'});
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(fake.vault.values, isEmpty);
  });

  testWidgets('a web page instead of an answer is explained, and can be tried again', (tester) async {
    phone(tester);
    final fake = FakeServer()..answers['/volunteer/dashboard'] = (_) => (502, '<html>Bad gateway</html>');
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    expect(find.textContaining('not available right now'), findsOneWidget);
    fake.answers.clear();
    await tester.tap(find.text('Try again').first);
    await tester.pumpAndSettle();
    expect(find.text('Dadar beach clean-up'), findsOneWidget);
  });

  testWidgets('admins are told that their screens come later', (tester) async {
    phone(tester);
    final fake = FakeServer(role: 'admin');
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    expect(find.text('Hello Asha'), findsOneWidget);
    expect(fake.requests, isEmpty);
  });

  test('a broken storage means signing in again', () async {
    final fake = FakeServer();
    fake.vault.values['session'] = '{"token":1}';
    await fake.sessions.load();
    expect(fake.sessions.value, isNull);
    expect(fake.vault.values, isEmpty);
    await fake.sessions.save(Session.fromJson(fake.session));
    expect(fake.vault.values, hasLength(1));
  });
}
