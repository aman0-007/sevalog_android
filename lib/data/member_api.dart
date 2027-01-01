import 'package:noctule/noctule.dart';

import 'api.dart';
import 'models.dart';
import 'outings.dart';
import 'people.dart';
import 'qr_code.dart';
import 'session_store.dart';
import 'tasks.dart';

/// What members ask the server.
extension MemberApi on Api {
  Future<List<Event>> outings() async => [for (final x in await list('/volunteer/events')) Event(x)];

  /// True when there was a place, false for the waitlist.
  Future<bool> signUp(String eventId) async =>
      ((await send('POST', '/volunteer/events/$eventId/register'))['data'] as Json)['status'] == 'registered';
  Future<void> withdraw(String eventId) => send('POST', '/volunteer/events/$eventId/withdraw');

  /// Checks in or out. Gives back the hours that were counted.
  Future<double> scan(QrCode code) async {
    final answer = await send('POST', '/volunteer/events/${code.isCheckIn ? 'check-in' : 'check-out'}', body: {'token': code.token});
    return number((answer['data'] as Json)['hours_logged']) ?? 0;
  }

  /// The key with which this phone says hi. It is a secret, so it stays in memory.
  Future<TokenKey> soundTicket(String eventId) async =>
      TokenKey.fromJson((await send('GET', '/volunteer/events/$eventId/sound-ticket'))['data'] as Json);

  Future<List<SevaTask>> myTasks() async => [for (final x in await list('/volunteer/tasks?limit=200')) SevaTask(x)];
  Future<SevaTask> myTask(String id) async => SevaTask((await send('GET', '/volunteer/tasks/$id'))['data'] as Json);

  Future<List<Certificate>> certificates() async => [for (final x in await list('/volunteer/certificates')) Certificate(x)];

  /// [type] is global, city or college.
  Future<List<Ranked>> leaderboard(String type) async => [
    for (final x in await list('/volunteer/leaderboard?type=$type&limit=20'))
      (
        name: [x['first_name'], if (filled(x['last_name_initial']) case final i?) '${i.replaceAll('.', '')}.'].join(' '),
        group: filled(x['group_tag']),
        hours: number(x['total_hours']) ?? 0,
        isMe: x['is_me'] as bool? ?? false,
      ),
  ];

  /// Badges that others earned, and news about outings.
  Future<List<({String text, DateTime at})>> news() async => [
    for (final x in await list('/volunteer/feed?limit=15'))
      if (instant(x['timestamp']) case final at?) (text: newsText(x), at: at),
  ];

  Future<Profile> profile() async => Profile((await send('GET', '/volunteer/profile'))['data'] as Json);
  Future<void> saveProfile(Json changes) async {
    await send('PUT', '/volunteer/profile', body: changes);
    await refreshUser();
  }
}

/// What everybody can do with their own account and their own tasks.
extension AccountApi on Api {
  /// Every other device is signed out; this one continues with a new token.
  Future<void> changePassword(String current, String next) async {
    final answer = await send('PUT', '/auth/change-password', body: {'currentPassword': current, 'newPassword': next});
    final session = sessions.value;
    if (session != null) await sessions.save(Session((answer['data'] as Json)['token'] as String, session.user));
  }

  Future<void> reportProgress(String taskId, TaskStatus status, String? remarks) {
    final side = sessions.value?.user.role == 'admin' ? 'admin' : 'volunteer';
    return send('PATCH', '/$side/tasks/$taskId/progress', body: {'status': status.key, 'volunteer_remarks': ?remarks});
  }
}

extension SignedInUser on SessionStore {
  String? get userId => value?.user.id;
}
