/// PostgreSQL sends decimal numbers as text.
double? number(Object? value) => value is num ? value.toDouble() : double.tryParse('$value');

/// "12.5", "12", "0.25"
String hoursText(double hours) => hours.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

typedef Json = Map<String, dynamic>;

class User {
  const User({
    required this.id,
    required this.role,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.emailVerified,
  });

  factory User.fromJson(Json json) => User(
    id: json['userId'] as String,
    role: json['role'] as String,
    firstName: json['firstName'] as String,
    lastName: json['lastName'] as String,
    email: json['email'] as String,
    emailVerified: json['emailVerified'] as bool? ?? true,
  );

  final String id, role, firstName, lastName, email;
  final bool emailVerified;

  Json toJson() => {
    'userId': id,
    'role': role,
    'firstName': firstName,
    'lastName': lastName,
    'email': email,
    'emailVerified': emailVerified,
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
  String get time => [start, end].nonNulls.map(_clock).join(' to ');

  static String _clock(String value) {
    final parts = value.split(':').map(int.parse).toList();
    final hour = parts[0] % 12 == 0 ? 12 : parts[0] % 12;
    return '$hour:${parts[1].toString().padLeft(2, '0')} ${parts[0] < 12 ? 'am' : 'pm'}';
  }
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
