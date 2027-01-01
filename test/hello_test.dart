import 'package:flutter_test/flutter_test.dart';
import 'package:humbloo/data/models.dart';
import 'package:humbloo/data/outings.dart';
import 'package:humbloo/screens/admin/code_screen.dart';
import 'package:humbloo/screens/admin/listening.dart';
import 'package:humbloo/screens/hello.dart';
import 'package:humbloo/screens/outings.dart';
import 'package:humbloo/screens/scan.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_sound.dart';
import 'fixtures.dart';
import 'support.dart';

final _ticket = {'purpose': 'ticket', 'domainId': 1, 'subjectId': 42, 'secret': 'c2VjcmV0', 'validUntil': 4102444800};
final _key = {'domainId': 1, 'secret': 'c2VjcmV0', 'validFrom': 1, 'validUntil': 4102444800};

Json _mine(String status, {bool left = false}) => event(
  'e1',
  'Beach cleaning at Juhu',
  const Duration(minutes: -40),
  mine: status,
  more: {
    'can_withdraw': false,
    if (status == 'present') 'check_in_time': ago(const Duration(minutes: 30)),
    if (left) ...{'check_out_time': ago(Duration.zero), 'hours_logged': '2.50'},
  },
);

FakeServer _member() => memberServer()..answers['/volunteer/events/e1/sound-ticket'] = (_) => ok(_ticket);

FakeServer _organiser(Answer Function(Json body) check) => adminServer()
  ..answers['/admin/events/e1/sound-key'] = ((_) => ok(_key))
  ..answers['/admin/events/e1/sound-check'] = check;

Json _person({bool already = false}) => {
  'first_name': 'Zoya',
  'last_name': 'Nair',
  'already': already,
  'status': 'present',
  'check_in_time': ago(Duration.zero),
  'check_out_time': null,
  'hours_logged': '0.00',
};

final _outing = Event(event('e1', 'Beach cleaning at Juhu', const Duration(minutes: -40)));

/// Lets messages between the app and the sound arrive, without waiting for animations.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

void main() {
  setUpAll(loadFonts);

  testWidgets('a member says hi, and it counts when the server says so', (tester) async {
    phone(tester);
    final sound = FakeSound();
    final fake = _member()..answers['/volunteer/events'] = (_) => ok([_mine('registered')]);
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    await tester.show(const OutingScreen('e1'));
    await tester.tap(find.text('Say hi to check in'));
    await _settle(tester);
    expect((sound.arguments['sendToken']!['key']! as Map)['subjectId'], 42);
    await sound.step('playing');
    await _settle(tester);
    expect(find.text('Saying hi'), findsOneWidget);
    await sound.step('playing', attempt: 2);
    await _settle(tester);
    expect(find.text('Saying hi again, louder'), findsOneWidget);

    await sound.answer('verified');
    await _settle(tester);
    expect(find.text('You’re here!'), findsNothing, reason: 'the organiser’s phone has not told the server yet');
    fake.answers['/volunteer/events'] = (_) => ok([_mine('present')]);
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);
    expect(find.text('You’re here!'), findsOneWidget);
    await tester.stop();
  });

  testWidgets('a lost answer still counts, and hours are shown when leaving', (tester) async {
    phone(tester);
    final sound = FakeSound();
    final fake = _member()..answers['/volunteer/events'] = (_) => ok([_mine('present', left: true)]);
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    await tester.show(HelloScreen(Event(_mine('present'))));
    await _settle(tester);
    await sound.answer('noAnswer');
    await _settle(tester);
    expect(find.text('2.5 hours are yours'), findsOneWidget);
    await tester.stop();
  });

  testWidgets('a member gets help when nobody hears, and can scan instead', (tester) async {
    phone(tester);
    final sound = FakeSound()..problem = 'speakerMuted';
    final fake = _member()..answers['/volunteer/events'] = (_) => ok([_mine('registered')]);
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    await tester.show(HelloScreen(Event(_mine('registered'))));
    await _settle(tester);
    expect(find.text('Your phone is on mute'), findsOneWidget);
    expect(sound.isOpen('sendToken'), isFalse);

    sound.problem = null;
    await tester.tap(find.text('Say hi again'));
    await _settle(tester);
    await sound.answer('noAnswer');
    await _settle(tester);
    expect(find.text('Nobody heard you'), findsOneWidget);

    // In the background the try ends, and it does not start again by itself after a problem
    await tester.tap(find.text('Say hi again'));
    await _settle(tester);
    expect(sound.isOpen('sendToken'), isTrue);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await _settle(tester);
    expect(sound.isOpen('sendToken'), isFalse);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);
    expect(sound.isOpen('sendToken'), isTrue);

    await tester.tap(find.text('Scan the code'));
    await tester.pumpAndSettle();
    expect(find.byType(ScanScreen), findsOneWidget);
    expect(sound.isOpen('sendToken'), isFalse, reason: 'leaving the page ends the sound');
    await tester.stop();
  });

  testWidgets('the organiser’s phone listens while it shows the code', (tester) async {
    phone(tester, size: const Size(390, 1100));
    final sound = FakeSound();
    final asked = <Json>[];
    var already = false;
    final fake = _organiser((body) {
      asked.add(body);
      return body['subject_id'] == 42
          ? ok(_person(already: already))
          : (400, {'success': false, 'message': 'Tara is still on the waitlist.'});
    });
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    await tester.show(CodeScreen(_outing));
    expect(sound.isOpen('listen'), isFalse, reason: 'the microphone is only for those who want it');

    await tester.tap(find.byType(Switch));
    await _settle(tester);
    expect(find.text('Listening'), findsOneWidget);
    expect(sound.arguments['listen']!['singleUse'], isFalse);
    await sound.hear(42);
    await _settle(tester);
    expect(find.text('Hi, Zoya!'), findsOneWidget);
    expect(asked.last, {'type': 'checkin', 'subject_id': 42});
    await tester.pump(const Duration(seconds: 7));
    expect(find.text('Listening'), findsOneWidget);

    already = true;
    await sound.hear(42);
    await _settle(tester);
    expect(find.text('Zoya Nair was checked in before.'), findsOneWidget);
    await sound.hear(7);
    await _settle(tester);
    expect(find.text('Tara is still on the waitlist.'), findsOneWidget);
    await sound.hear(42, type: 'repeated');
    await _settle(tester);
    expect(asked, hasLength(3));

    already = false;
    await tester.tap(find.text('Leaving'));
    await _settle(tester);
    await sound.hear(42);
    await _settle(tester);
    expect(asked.last['type'], 'checkout');
    expect(find.text('Bye, Zoya!'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await _settle(tester);
    expect(sound.isOpen('listen'), isFalse);
    expect(fake.settings.listens, isFalse);
    await tester.stop();
  });

  testWidgets('an iPhone offers only the QR code', (tester) async {
    phone(tester);
    final fake = _member()..answers['/volunteer/events'] = (_) => ok([_mine('registered')]);
    await fake.start(tester, signedIn: true);
    await tester.pumpAndSettle();
    await tester.show(const OutingScreen('e1'));
    expect(find.text('Scan to check in'), findsOneWidget);
    expect(find.textContaining('Say hi'), findsNothing);
    await tester.stop();
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  forEveryPhone((kind, start, shot) {
    testWidgets('saying hi, $kind', (tester) async {
      final sound = FakeSound();
      final fake = _member()..answers['/volunteer/events'] = (_) => ok([_mine('registered')]);
      await start(tester, fake);
      await tester.show(const OutingScreen('e1'));
      await shot(tester, '90-hello-button');
      await tester.show(HelloScreen(Event(_mine('registered'))));
      await _settle(tester);
      await sound.step('playing');
      await shot(tester, '91-hello');
      await sound.step('listening');
      await shot(tester, '92-hello-answer');
      await sound.answer('noAnswer');
      await shot(tester, '93-hello-missed');
      await tester.tap(find.text('Say hi again'));
      await _settle(tester);
      fake.answers['/volunteer/events'] = (_) => ok([_mine('present')]);
      await sound.answer('verified');
      await shot(tester, '94-hello-met');
      await tester.stop();
    });

    testWidgets('listening, $kind', (tester) async {
      final sound = FakeSound();
      await start(tester, _organiser((_) => ok(_person())));
      await tester.show(CodeScreen(_outing));
      await tester.ensureVisible(find.byType(Switch));
      await shot(tester, '95-listen-off');
      await tester.tap(find.byType(Switch));
      await _settle(tester);
      Future<void> toCard() async {
        await Scrollable.ensureVisible(tester.element(find.byType(ListeningCard)), alignment: 1);
        await _settle(tester);
      }

      await toCard();
      await shot(tester, '96-listening');
      await sound.hear(42);
      await _settle(tester);
      await toCard();
      await expectLater(find.byType(MaterialApp), matchesGoldenFile('screens/97-heard-$kind.png'));
      await tester.stop();
    });
  });
}
