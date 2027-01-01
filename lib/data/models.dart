/// PostgreSQL sends decimal numbers as text.
double? number(Object? value) => value is num ? value.toDouble() : double.tryParse('$value');

/// "12.5", "12", "0.25"
String hoursText(double hours) => hours.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

int wholeNumber(Object? value) => (number(value) ?? 0).round();

/// Null for an empty text.
String? filled(Object? value) => value is String && value.trim().isNotEmpty ? value.trim() : null;

DateTime? instant(Object? value) => value is String ? DateTime.tryParse(value)?.toUtc() : null;

typedef Json = Map<String, dynamic>;

class User {
  const User({
    required this.id,
    required this.role,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.emailVerified,
    this.adminLevel,
  });

  factory User.fromJson(Json json) => User(
    id: json['userId'] as String,
    role: json['role'] as String,
    firstName: json['firstName'] as String,
    lastName: json['lastName'] as String,
    email: json['email'] as String,
    emailVerified: json['emailVerified'] as bool? ?? true,
    adminLevel: json['adminLevel'] as String?,
  );

  final String id, role, firstName, lastName, email;
  final bool emailVerified;

  /// full or coordinator; only full admins change the accounts of others.
  final String? adminLevel;
  bool get isAdmin => role == 'admin';
  bool get isFullAdmin => isAdmin && adminLevel == 'full';

  Json toJson() => {
    'userId': id,
    'role': role,
    'firstName': firstName,
    'lastName': lastName,
    'email': email,
    'emailVerified': emailVerified,
    'adminLevel': ?adminLevel,
  };
}

class Session {
  const Session(this.token, this.user);
  factory Session.fromJson(Json json) => Session(json['token'] as String, User.fromJson(json['user'] as Json));

  final String token;
  final User user;
  Json toJson() => {'token': token, 'user': user.toJson()};
}

class Impact {
  const Impact({this.hours = 0, this.activities = 0, this.nextRankHours, this.badges = const {}});

  factory Impact.fromJson(Json json) => Impact(
    hours: number(json['total_hours_logged']) ?? 0,
    activities: (number(json['total_activities_attended']) ?? 0).round(),
    nextRankHours: number(json['next_rank_hours']),
    badges: {
      for (final badge in json['earned_badges'] as List? ?? const [])
        (badge as Json)['name'] as String: DateTime.tryParse('${badge['awarded_at']}'),
    },
  );

  final double hours;
  final int activities;
  final double? nextRankHours;

  /// Name and day of every badge that was earned.
  final Map<String, DateTime?> badges;
}

/// An event on the dashboard: one that is coming up, or one that was attended.
class Outing {
  const Outing({required this.id, required this.title, required this.date, this.start, this.end, this.place, this.hours});

  factory Outing.fromJson(Json json) => Outing(
    id: json['event_id'] as String,
    title: json['title'] as String,
    date: DateTime.parse((json['event_date'] as String).substring(0, 10)),
    start: json['start_time'] as String?,
    end: json['end_time'] as String?,
    place: json['location_name'] as String?,
    hours: number(json['hours_logged']),
  );

  final String id, title;

  /// A day in India, without a time.
  final DateTime date;
  final String? start, end, place;
  final double? hours;

  /// "9:00 am to 12:30 pm"
  String get time => [start, end].nonNulls.map(clockText).join(' to ');

  /// From half an hour before the start until two hours after the end codes can be scanned.
  bool isNow(DateTime now) =>
      start != null &&
      now.isAfter(inIndia(date, start!).subtract(const Duration(minutes: 30))) &&
      now.isBefore(inIndia(date, end ?? start!).add(const Duration(hours: 2)));
}

class Dashboard {
  const Dashboard({this.impact = const Impact(), this.upcoming = const [], this.history = const []});

  factory Dashboard.fromJson(Json json) {
    List<Outing> outings(String key) => [for (final e in json[key] as List? ?? const []) Outing.fromJson(e as Json)];
    return Dashboard(
      impact: Impact.fromJson(json['impact'] as Json? ?? const {}),
      upcoming: outings('upcomingEvents'),
      history: outings('recentHistory'),
    );
  }

  final Impact impact;
  final List<Outing> upcoming, history;
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
String monthText(DateTime date) => _months[date.month - 1];
String dayText(DateTime date) => '${date.day} ${monthText(date)} ${date.year}';
String weekdayText(DateTime date) => '${_days[date.weekday - 1]}, ${date.day} ${monthText(date)}';

/// "9:00 am" from "09:00" or "09:00:00"
String clockText(String value) {
  final parts = value.split(':').map(int.parse).toList();
  final hour = parts[0] % 12 == 0 ? 12 : parts[0] % 12;
  return '$hour:${parts[1].toString().padLeft(2, '0')} ${parts[0] < 12 ? 'am' : 'pm'}';
}

const _india = Duration(hours: 5, minutes: 30);

/// The moment when a clock in India shows this day and time, wherever the phone is.
DateTime inIndia(DateTime day, String time) {
  final parts = time.split(':').map(int.parse).toList();
  return DateTime.utc(day.year, day.month, day.day, parts[0], parts[1]).subtract(_india);
}

/// What calendars and clocks in India show at this moment.
DateTime indianClock(DateTime moment) => moment.toUtc().add(_india);

String _two(int value) => '$value'.padLeft(2, '0');

/// "2027-01-31", as the server wants it
String isoDay(DateTime day) => '${day.year}-${_two(day.month)}-${_two(day.day)}';
String isoTime(int hour, int minute) => '${_two(hour)}:${_two(minute)}';

/// "Sat, 9 Jan, 9:30 am"
String momentText(DateTime moment) {
  final local = indianClock(moment);
  return '${weekdayText(local)}, ${clockText(isoTime(local.hour, local.minute))}';
}
