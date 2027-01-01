import 'package:flutter_test/flutter_test.dart';
import 'package:humbloo/data/honours.dart';
import 'package:humbloo/data/models.dart';
import 'package:humbloo/data/outings.dart';
import 'package:humbloo/data/people.dart';
import 'package:humbloo/data/qr_code.dart';
import 'package:humbloo/data/rules.dart';
import 'package:humbloo/screens/badges.dart';

import 'fixtures.dart';
import 'support.dart';

void main() {
  test('only useful emails and Indian mobile numbers are accepted', () {
    expect(Rules.email(' asha@example.com '), isNull);
    for (final wrong in ['', 'asha', 'asha@example', 'a b@example.com']) {
      expect(Rules.email(wrong), isNotNull, reason: wrong);
    }
    for (final right in ['9876543210', '98765 43210', '+91 98765-43210']) {
      expect(Rules.phone(right), isNull, reason: right);
    }
    for (final wrong in ['', '12345', '+1 9876543210', '98765432101']) {
      expect(Rules.phone(wrong), isNotNull, reason: wrong);
    }
    expect(Rules.optionalPhone(''), isNull);
    expect(Rules.pincode('400071'), isNull);
    expect(Rules.pincode('4000'), isNotNull);
  });

  test('passwords count as the server counts them', () {
    expect(Rules.newPassword('1234567', 7), isNotNull);
    expect(Rules.newPassword('12345678', 8), isNull);
    expect(Rules.newPassword('पासवर्ड' * 4, 84), isNotNull);
    expect(
      [
        for (final x in ['', 'abc', 'abcdefgh', 'Abcdefg1', 'Abcdefg1!']) Rules.passwordStrength(x),
      ],
      [0, 1, 2, 3, 4],
    );
  });

  test('volunteers are 14 to 60', () {
    final today = DateTime(2027, 1, 1);
    expect(Rules.youngest(today), DateTime(2013, 1, 1));
    expect(Rules.oldest(today), DateTime(1966, 1, 2));
  });

  test('ranks start at the hours of the server', () {
    expect(
      [
        for (final hours in [0.0, 14.99, 15.0, 59.5, 60.0, 100.0, 900.0]) Rank.indexFor(hours),
      ],
      [0, 0, 1, 3, 4, 6, 6],
    );
  });

  test('the dashboard of the server is understood', () {
    final data = Dashboard.fromJson(dashboard());
    expect(data.impact.hours, 38.5);
    expect(data.impact.badges.keys, contains('Halfway There!'));
    expect(data.upcoming.single.time, '7:00 am to 10:30 am');
    expect(data.history.first.hours, 4);
    expect(const Dashboard().impact.hours, 0);
    expect(Dashboard.fromJson({}).upcoming, isEmpty);
  });

  test('the log of the server is said in simple words', () {
    final log = steps([
      {'action': 'Earned the "Century Club" badge! 🎉', 'timestamp': '2026-12-20T08:30:00.000Z', 'first_name': 'Asha'},
      {'action': 'Volunteer registration completed', 'timestamp': '2026-12-20T08:30:00.000Z'},
      {'action': 'Something new', 'timestamp': '2026-12-20T08:30:00.000Z'},
    ]);
    expect([for (final x in log) x.what], ['Earned the badge Century Club', 'Signed up', 'Something new']);
    expect(newsText({'action': 'Event Cancelled', 'event_title': 'Beach'}), 'Beach is cancelled');
  });

  test('an outing knows in Indian time what is possible', () {
    final now = DateTime.now();
    Event at(Duration start, {String status = 'published'}) => Event(event('e', 'x', start, status: status));
    expect(at(const Duration(minutes: 20)).canShowCheckIn(now), isTrue);
    expect(at(const Duration(minutes: 40)).canShowCheckIn(now), isFalse);
    expect(at(const Duration(minutes: 20)).canShowCheckOut(now), isFalse);
    expect(at(const Duration(days: -1)).canComplete(now), isTrue);
    expect(at(const Duration(days: 1)).canComplete(now), isFalse);
    expect(at(const Duration(days: -1), status: 'draft').canPublish(now), isFalse);
    expect(inIndia(DateTime(2027, 1, 10), '07:00').toUtc(), DateTime.utc(2027, 1, 10, 1, 30));
  });

  test('only codes of an outing are sent to the server', () {
    expect(QrCode.parse(qrToken('checkin'))!.isCheckIn, isTrue);
    expect(QrCode.parse(qrToken('checkout'))!.isCheckIn, isFalse);
    for (final wrong in ['', 'https://example.org', 'a.b.c', qrToken('other')]) {
      expect(QrCode.parse(wrong), isNull, reason: wrong);
    }
  });

  test('badges say what is missing', () {
    final impact = Dashboard.fromJson(dashboard()).impact;
    final finisher = honours.firstWhere((h) => h.name == 'The Finisher');
    expect(finisher.remaining(impact), '21.5 hours to go');
    expect(finisher.progress(impact), closeTo(.64, .01));
    expect(nextHonour(impact)!.name, 'The Finisher');
    expect(nextHonour(const Impact(badges: {}))!.name, 'The First Brick');
    expect(honours.map((h) => h.name).toSet().length, 21);
  });

  test('a badge that the app does not know yet is still shown', () {
    expect(allHonours(const Impact(badges: {'New one': null})).last.name, 'New one');
  });
}
