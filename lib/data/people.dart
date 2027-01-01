import 'models.dart';
import 'outings.dart';

/// The details a member wrote about themselves.
class Profile {
  const Profile(this.json);
  final Json json;

  String get(String key) => '${json[key] ?? ''}';
  Set<String> several(String key) => {...(json[key] as List? ?? const []).cast<String>()};
  DateTime? get birthday => json['date_of_birth'] == null ? null : DateTime.tryParse(get('date_of_birth').substring(0, 10));
}

class Certificate {
  const Certificate(this.json);
  final Json json;

  String get id => json['certificate_id'] as String;
  String get type => json['type'] as String;
  bool get isMaster => type == 'master';
  double get hours => number(json['hours_credited']) ?? 0;
  DateTime get issuedAt => instant(json['issued_at']) ?? DateTime.now();
  String get name => '${json['first_name']} ${json['last_name']}';
  String? get description => filled(json['description']);
  String get title => isMaster ? '60 hours of seva' : filled(json['event_title']) ?? (type == 'task' ? 'A finished task' : 'An outing');
}

/// A line of the list with the most hours.
typedef Ranked = ({String name, String? group, double hours, bool isMe});

/// A volunteer in the list of the organisers.
class Member {
  const Member(this.json);
  final Json json;

  String get id => json['user_id'] as String;
  String get name => '${json['first_name']} ${json['last_name']}';
  String get firstName => json['first_name'] as String;
  String get lastName => json['last_name'] as String;
  String get email => json['email'] as String;
  String? get phone => filled(json['phone_number']);
  String? get city => filled(json['city']);
  bool get isActive => json['is_active'] as bool? ?? true;
  double get hours => number(json['total_hours_served']) ?? 0;
  int get activities => wholeNumber(json['total_activities_count']);
  DateTime? get since => instant(json['created_at']);

  /// Some details are only for full admins.
  bool get isRestricted => json['is_restricted'] as bool? ?? false;
  String? text(String key) => filled(json[key]);
  List<String> several(String key) => (json[key] as List? ?? const []).cast<String>();

  List<Attended> get history => [
    for (final x in (json['attendance_history'] as List? ?? const []).cast<Json>())
      (
        title: x['title'] as String,
        date: DateTime.parse((x['event_date'] as String).substring(0, 10)),
        status: Guest.statusText(x['status'] as String),
        hours: number(x['hours_logged']) ?? 0,
      ),
  ];
}

typedef Attended = ({String title, DateTime date, String status, double hours});

/// The first page of the organisers.
class Overview {
  const Overview(this.json);
  final Json json;

  Json get _numbers => json['overview'] as Json? ?? const {};
  int count(String key) => wholeNumber(_numbers[key]);
  double get hours => number(_numbers['total_seva_hours']) ?? 0;

  List<({String id, String title, DateTime date, String time, int signedUp, int needed})> get upcoming => [
    for (final x in (json['upcomingEvents'] as List? ?? const []).cast<Json>())
      (
        id: x['event_id'] as String,
        title: x['title'] as String,
        date: DateTime.parse((x['event_date'] as String).substring(0, 10)),
        time: clockText(x['start_time'] as String),
        signedUp: wholeNumber(x['current_registered_count']),
        needed: wholeNumber(x['volunteers_needed']),
      ),
  ];

  List<({String id, String name, double hours})> get top => [
    for (final x in (json['topVolunteers'] as List? ?? const []).cast<Json>())
      (id: x['user_id'] as String, name: '${x['first_name']} ${x['last_name']}', hours: number(x['total_hours_logged']) ?? 0),
  ];

  List<({LogLine step, String? event})> get activity {
    final list = (json['recentActivity'] as List? ?? const []).cast<Json>();
    return [for (final (i, step) in steps(list).indexed) (step: step, event: filled(list[i]['event_title']))];
  }
}

/// "Asha R. earned the badge Century Club"
String newsText(Json x) {
  final action = '${x['action']}', event = filled(x['event_title']) ?? 'An outing';
  final name = [filled(x['first_name']), if (filled(x['last_name_initial']) case final i?) '$i.'].nonNulls.join(' ');
  return switch (action) {
    'Event Published' => 'New: $event',
    'Event Completed' => '$event is done. Thank you, everybody!',
    'Event Cancelled' => '$event is cancelled',
    _ when action.startsWith('Earned the ') => '${name.isEmpty ? 'Somebody' : name} earned the badge ${badgeName(action)}',
    _ => '$event: $action',
  };
}
