import 'package:noctule/noctule.dart';

import 'api.dart';
import 'models.dart';
import 'outings.dart';
import 'people.dart';
import 'tasks.dart';

/// Some rows of a long list, and how many there are in all.
typedef Rows<T> = ({List<T> items, int total});

/// What organisers ask the server.
extension AdminApi on Api {
  Future<Rows<T>> _rows<T>(String path, Map<String, String?> query, T Function(Json) read) async {
    final asked = {
      for (final MapEntry(:key, :value) in query.entries)
        if (value != null && value.isNotEmpty) key: value,
    };
    final answer = await send('GET', '/admin/$path?${Uri(queryParameters: asked).query}');
    final items = [for (final x in (answer['data'] as List).cast<Json>()) read(x)];
    return (items: items, total: wholeNumber((answer['pagination'] as Json?)?['totalRecords'] ?? items.length));
  }

  Future<Overview> overview() async => Overview((await send('GET', '/admin/dashboard-stats'))['data'] as Json);

  Future<Rows<Event>> events({String? search, String? status, String sortBy = 'date', String sortOrder = 'DESC', int limit = 50}) =>
      _rows('events', {'search': search, 'status': status, 'sortBy': sortBy, 'sortOrder': sortOrder, 'limit': '$limit'}, Event.new);
  Future<Event> event(String id) async => Event((await send('GET', '/admin/events/$id'))['data'] as Json);

  /// Creates an outing, or changes the one with this [id].
  Future<Event> saveEvent(Json fields, {String? id}) async =>
      Event((await send(id == null ? 'POST' : 'PUT', '/admin/events${id == null ? '' : '/$id'}', body: fields))['data'] as Json);

  /// publish, complete, cancel or archive
  Future<void> moveEvent(String id, String action) => send('POST', '/admin/events/$id/$action');
  Future<void> deleteEvent(String id) => send('DELETE', '/admin/events/$id');

  Future<({String token, Duration fresh})> qrCode(String eventId, {required bool checkIn}) async {
    final data = (await send('GET', '/admin/events/$eventId/qr-token?type=${checkIn ? 'checkin' : 'checkout'}'))['data'] as Json;
    return (token: data['token'] as String, fresh: Duration(milliseconds: wholeNumber(data['refreshIntervalMs'])));
  }

  /// Recognises everybody who says hi at this outing. It is a secret, so it stays in memory.
  Future<IssuerKey> soundKey(String eventId) async =>
      IssuerKey.fromJson((await send('GET', '/admin/events/$eventId/sound-key'))['data'] as Json);

  /// Checks in or out the person with this number in the sound.
  Future<({String name, String firstName, bool already})> soundCheck(String eventId, int number, {required bool checkIn}) async {
    final data =
        (await send(
              'POST',
              '/admin/events/$eventId/sound-check',
              body: {'type': checkIn ? 'checkin' : 'checkout', 'subject_id': number},
            ))['data']
            as Json;
    return (name: '${data['first_name']} ${data['last_name']}', firstName: data['first_name'] as String, already: data['already'] as bool);
  }

  Future<void> saveAttendance(String eventId, String attendanceId, Json changes) =>
      send('PATCH', '/admin/events/$eventId/attendance/$attendanceId', body: changes);

  Future<Rows<Member>> members({String? search, String? status, String sortBy = 'name', int limit = 50}) => _rows('volunteers', {
    'search': search,
    'status': status,
    'sortBy': sortBy,
    'sortOrder': sortBy == 'name' ? 'ASC' : 'DESC',
    'limit': '$limit',
  }, Member.new);
  Future<Member> member(String id) async => Member((await send('GET', '/admin/volunteers/$id'))['data'] as Json);
  Future<void> saveMember(String id, Json changes) => send('PATCH', '/admin/volunteers/$id', body: changes);
  Future<void> deactivate(String id) => send('DELETE', '/admin/volunteers/$id');
  Future<void> reactivate(String id) => send('POST', '/admin/volunteers/$id/reactivate');

  /// Organisers can get tasks, too.
  Future<List<({String id, String name})>> organisers() async => [
    for (final x in await list('/admin/admins')) (id: x['user_id'] as String, name: '${x['first_name']} ${x['last_name']}'),
  ];

  Future<Rows<SevaTask>> tasks({TaskStatus? status, String? assignedTo, String? eventId, int limit = 50}) =>
      _rows('tasks', {'status': status?.key, 'assigned_to': assignedTo, 'event_id': eventId, 'limit': '$limit'}, SevaTask.new);
  Future<SevaTask> task(String id) async => SevaTask((await send('GET', '/admin/tasks/$id'))['data'] as Json);
  Future<void> saveTask(Json fields, {String? id}) =>
      send(id == null ? 'POST' : 'PUT', '/admin/tasks${id == null ? '' : '/$id'}', body: fields);
  Future<void> moveTask(String id, TaskStatus status, {String? remarks, double? hours}) =>
      send('PATCH', '/admin/tasks/$id/status', body: {'status': status.key, 'admin_remarks': ?remarks, 'hours_awarded': ?hours});
  Future<void> deleteTask(String id) => send('DELETE', '/admin/tasks/$id');
}
