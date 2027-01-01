import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:humbloo/app.dart';
import 'package:humbloo/data/api.dart';
import 'package:humbloo/data/models.dart';
import 'package:humbloo/data/session_store.dart';
import 'package:humbloo/settings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MemoryVault implements Vault {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> clear() async => values.clear();
}

typedef Answer = (int status, Object body);

Answer ok([Object? data, int? total]) => (
  200,
  {
    'success': true,
    'data': data,
    if (total != null) 'pagination': {'totalRecords': total, 'pageSize': 50, 'currentPage': 1, 'totalPages': 1},
  },
);

Json user({String role = 'volunteer', bool verified = true, String? level}) => {
  'userId': 'u1',
  'role': role,
  'adminLevel': level ?? (role == 'admin' ? 'full' : null),
  'firstName': 'Asha',
  'lastName': 'Rao',
  'email': 'asha@example.com',
  'emailVerified': verified,
};

/// What the real server sends, with decimals as text.
Json dashboard({String hours = '38.50', int activities = 11}) => {
  'impact': {
    'total_activities_attended': activities,
    'total_hours_logged': hours,
    'next_rank_hours': '6.50',
    'earned_badges': [
      {'badge_id': 1, 'name': 'The First Brick', 'icon_name': 'check-circle', 'awarded_at': '2026-02-10T08:30:00.000Z'},
      {'badge_id': 2, 'name': 'Halfway There!', 'icon_name': 'star', 'awarded_at': '2026-11-20T08:30:00.000Z'},
      {'badge_id': 3, 'name': 'Consistent Contributor', 'icon_name': 'activity', 'awarded_at': '2026-10-02T08:30:00.000Z'},
      {'badge_id': 4, 'name': 'Mural Maestro', 'icon_name': 'paint-bucket', 'awarded_at': '2026-12-12T08:30:00.000Z'},
    ],
  },
  'upcomingEvents': [
    {
      'event_id': 'e1',
      'title': 'Dadar beach clean-up',
      'event_date': '2027-01-10',
      'start_time': '07:00:00',
      'end_time': '10:30:00',
      'location_name': 'Dadar Chowpatty',
      'location_address': 'Mumbai',
    },
  ],
  'recentHistory': [
    {'event_id': 'e0', 'title': 'Painting the school wall', 'event_date': '2026-12-12', 'hours_logged': '4.00'},
    {'event_id': 'e9', 'title': 'Evening study group', 'event_date': '2026-12-05', 'hours_logged': '2.50'},
  ],
};

/// The app with a server made of functions. [requests] remembers what was asked.
class FakeServer {
  FakeServer({this.verified = true, this.role = 'volunteer', this.level});

  final bool verified;
  final String role;
  final String? level;
  final vault = MemoryVault();
  final requests = <http.Request>[];
  bool offline = false;
  final answers = <String, Answer Function(Json body)>{};

  late final sessions = SessionStore(vault);
  late final api = Api('https://test.invalid/api', sessions, client: MockClient(_answer));
  late Settings settings;

  Json get session => {'token': 't1', 'user': user(role: role, verified: verified, level: level)};
  Json body(int index) => jsonDecode(requests[index].body) as Json;
  List<String> get paths => [for (final r in requests) '${r.method} ${r.url.path.substring(4)}'];

  Future<http.Response> _answer(http.Request request) async {
    requests.add(request);
    if (offline) throw http.ClientException('offline');
    final path = request.url.path.substring(4);
    final body = request.body.isEmpty ? <String, dynamic>{} : jsonDecode(request.body) as Json;
    final (status, answer) =
        (answers['${request.method} $path'] ?? answers[path])?.call(body) ??
        switch (path) {
          '/auth/login' || '/auth/register' => (200, {'success': true, 'data': session}),
          '/auth/me' => (200, {'success': true, 'data': user(role: role, verified: verified, level: level)}),
          '/auth/forgot-password' => (200, {'success': true, 'message': 'sent'}),
          '/volunteer/dashboard' => (200, {'success': true, 'data': dashboard()}),
          _ => (404, {'success': false, 'message': 'Not found'}),
        };
    return http.Response(
      answer is String ? answer : jsonEncode(answer),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  Future<void> start(WidgetTester tester, {bool introSeen = true, bool signedIn = false, ThemeMode? theme}) async {
    SharedPreferences.setMockInitialValues({'introSeen': introSeen, if (theme != null) 'theme': theme.name});
    settings = Settings(await SharedPreferences.getInstance());
    if (signedIn) vault.values['session'] ??= jsonEncode(session);
    await sessions.load();
    await tester.pumpWidget(HumblooApp(api: api, settings: settings));
    await tester.pump();
  }
}

/// A phone with this many points. The default is a usual one.
void phone(WidgetTester tester, {Size size = const Size(390, 844), double text = 1, bool calm = true}) {
  tester.view
    ..devicePixelRatio = 2
    ..physicalSize = size * 2;
  tester.platformDispatcher
    ..textScaleFactorTestValue = text
    ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: calm);
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher
      ..clearTextScaleFactorTestValue()
      ..clearAccessibilityFeaturesTestValue();
  });
}

Finder field(String label) => find.descendant(
  of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
  matching: find.byType(EditableText),
);

extension Pages on WidgetTester {
  /// Opens a page above the ones that are open.
  Future<void> show(Widget page) async {
    open<void>(element(find.byType(Scaffold).first), page).ignore();
    await pumpAndSettle();
  }

  /// Ends the clocks of the app before the test ends.
  Future<void> stop() => pumpWidget(const SizedBox());
}

typedef Start = Future<void> Function(WidgetTester tester, FakeServer fake);
typedef Shot = Future<void> Function(WidgetTester tester, String name);

/// A usual phone, a small one with large letters, and a dark one.
void forEveryPhone(void Function(String kind, Start start, Shot shot) tests) {
  for (final (kind, size, text, theme) in [
    ('phone', const Size(390, 844), 1.0, ThemeMode.light),
    ('small', const Size(320, 568), 1.3, ThemeMode.light),
    ('dark', const Size(390, 844), 1.0, ThemeMode.dark),
  ]) {
    tests(
      kind,
      (tester, fake) async {
        phone(tester, size: size, text: text);
        await fake.start(tester, signedIn: true, theme: theme);
        await tester.pumpAndSettle();
      },
      (tester, name) async {
        await tester.pumpAndSettle();
        await expectLater(find.byType(HumblooApp), matchesGoldenFile('screens/$name-$kind.png'));
      },
    );
  }
}

/// The pictures use the real letters and icons.
Future<void> loadFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in manifest.cast<Json>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Json>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}
