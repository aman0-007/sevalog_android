import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'models.dart';
import 'session_store.dart';

/// A problem with a message that can be shown as it is.
class ApiException implements Exception {
  const ApiException(this.message, [this.code, this.fields = const {}]);
  final String message;
  final String? code;

  /// What is wrong with single fields of a form.
  final Map<String, String> fields;
  bool get isOffline => code == 'OFFLINE';

  @override
  String toString() => message;
}

/// The only place that talks to the server.
class Api {
  Api(this.baseUrl, this.sessions, {http.Client? client}) : _client = client ?? http.Client();

  final String baseUrl;
  final SessionStore sessions;
  final http.Client _client;

  /// Counts what was changed on the server. Open pages load again when it goes up.
  final changes = ValueNotifier(0);

  static const _patience = Duration(seconds: 25);

  Future<void> signIn(String email, String password) async =>
      _start(await send('POST', '/auth/login', body: {'email': email.trim(), 'password': password}, signedIn: false));

  /// Creates the account and signs in.
  Future<void> register(Json profile) async => _start(await send('POST', '/auth/register', body: profile, signedIn: false));

  Future<void> _start(Json answer) => sessions.save(Session.fromJson(answer['data'] as Json));

  /// The answer is the same whether or not the account exists.
  Future<void> requestPasswordReset(String email) => send('POST', '/auth/forgot-password', body: {'email': email.trim()}, signedIn: false);

  Future<String> resendVerification() async => '${(await send('POST', '/auth/resend-verification'))['message']}';

  /// Picks up a changed name or a confirmed email address.
  Future<void> refreshUser() async {
    final before = sessions.value;
    if (before == null) return;
    final user = User.fromJson((await send('GET', '/auth/me'))['data'] as Json);
    if (sessions.value?.token == before.token && jsonEncode(user.toJson()) != jsonEncode(before.user.toJson())) {
      await sessions.save(Session(before.token, user));
    }
  }

  /// Without a connection this is the last known dashboard.
  Future<({Dashboard dashboard, bool saved})> dashboard() async {
    final token = sessions.value?.token;
    try {
      final data = (await send('GET', '/volunteer/dashboard'))['data'] as Json;
      final dashboard = Dashboard.fromJson(data);
      if (token != null) await sessions.saveDashboard(data, token: token);
      return (dashboard: dashboard, saved: false);
    } on ApiException catch (error) {
      final saved = error.isOffline ? await sessions.savedDashboard() : null;
      if (saved == null) rethrow;
      return (dashboard: Dashboard.fromJson(saved), saved: true);
    }
  }

  Future<List<Json>> list(String path) async => ((await send('GET', path))['data'] as List).cast<Json>();

  /// One request. The calls for members and organisers are in member_api.dart and admin_api.dart.
  Future<Json> send(String method, String path, {Json? body, bool signedIn = true}) async {
    final token = signedIn ? sessions.value?.token : null;
    final request = http.Request(method, Uri.parse('$baseUrl$path'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final http.Response answer;
    try {
      answer = await _client.send(request).then(http.Response.fromStream).timeout(_patience);
    } catch (_) {
      throw const ApiException('No connection. Please check your internet and try again.', 'OFFLINE');
    }

    Json? envelope;
    try {
      envelope = jsonDecode(utf8.decode(answer.bodyBytes)) as Json;
    } catch (_) {
      // A proxy or a hotel wifi answers with a web page
    }
    if (answer.statusCode == 401 && token != null) {
      // A late answer must not end a newer session
      if (sessions.value?.token == token) await sessions.signOut();
      throw const ApiException('You were signed out. Please log in again.', 'SESSION_ENDED');
    }
    if (answer.statusCode ~/ 100 == 2 && envelope != null) {
      if (method != 'GET' && !path.startsWith('/auth/')) changes.value++;
      return envelope;
    }
    if (envelope?['message'] case final String message) {
      throw ApiException(message, envelope?['code'] as String?, {
        for (final error in envelope?['errors'] as List? ?? const [])
          if (error case {'field': final String field, 'message': final String text}) field: text,
      });
    }
    throw ApiException(
      answer.statusCode == 429
          ? 'Too many attempts. Please wait a few minutes.'
          : 'Humbloo is not available right now. Please try again later.',
    );
  }
}

/// Two answers at the same time. When one fails, its problem is the problem of both.
Future<(A, B)> both<A, B>(Future<A> a, Future<B> b) async {
  try {
    return await (a, b).wait;
  } on ParallelWaitError<(A?, B?), (AsyncError?, AsyncError?)> catch (failed) {
    final error = failed.errors.$1 ?? failed.errors.$2!;
    Error.throwWithStackTrace(error.error, error.stackTrace);
  }
}
