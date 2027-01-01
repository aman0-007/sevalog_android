import 'models.dart';

/// The categories of the server.
const categories = [
  'Teaching & Mentorship',
  'Tech & Development',
  'Media & Photography',
  'Content & Design',
  'Wall Painting',
  'Core & Planning',
  'Other',
];

/// What a member can do with an outing now, or how it ended.
enum MyState {
  open('Open'),
  full('Full'),
  closed('Sign-up closed'),
  signedUp('You are in'),
  canCheckIn('Check in now'),
  waiting('On the waitlist'),
  canCheckOut('Checked in'),
  attended('You were there'),
  missed('Missed'),
  notRecorded('Not recorded'),
  over('Over'),
  cancelled('Cancelled');

  const MyState(this.label);
  final String label;
}

/// An outing with everything the server knows about it. Members and organisers use the same one.
class Event {
  const Event(this.json);
  final Json json;

  String get id => json['event_id'] as String;
  String get title => json['title'] as String;
  String? get description => filled(json['description']);
  String get category => json['category'] as String? ?? 'Other';

  /// draft, published, completed, cancelled or archived
  String get status => json['status'] as String;
  DateTime get date => DateTime.parse((json['event_date'] as String).substring(0, 10));
  String get startTime => (json['start_time'] as String).substring(0, 5);
  String get endTime => (json['end_time'] as String).substring(0, 5);
  DateTime get startsAt => inIndia(date, startTime);
  DateTime get endsAt => inIndia(date, endTime);
  String get time => '${clockText(startTime)} to ${clockText(endTime)}';
  String? get place => filled(json['location_name']);
  String? get address => filled(json['location_address']);
  String? get mapLink => filled(json['google_maps_link']);
  String? get contactName => filled(json['contact_person_name']);
  String? get contactPhone => filled(json['contact_person_phone']);
  int get needed => wholeNumber(json['volunteers_needed']);
  int get minimum => json['min_volunteers'] == null ? 1 : wholeNumber(json['min_volunteers']);
  int? get maximum => json['max_volunteers'] == null ? null : wholeNumber(json['max_volunteers']);
  DateTime? get deadline => instant(json['registration_deadline']);
  bool get registrationOpen => json['registration_open'] as bool? ?? false;

  /// How many signed up. Members and organisers get it under different names.
  int get signedUp => wholeNumber(json['current_registrations'] ?? json['volunteers_registered']);

  // Only for members
  bool get isFull => json['is_full'] as bool? ?? false;
  bool get canWithdraw => json['can_withdraw'] as bool? ?? false;
  String? get myStatus => json['user_registration_status'] as String?;
  DateTime? get checkedInAt => instant(json['check_in_time']);
  DateTime? get checkedOutAt => instant(json['check_out_time']);
  double get myHours => number(json['hours_logged']) ?? 0;

  /// Organisers closed it, or its time has passed.
  bool isOver(DateTime now) => const ['completed', 'archived', 'cancelled'].contains(status) || !now.isBefore(endsAt);

  bool get isMine => const ['registered', 'waitlisted', 'present'].contains(myStatus);

  MyState myState(DateTime now) {
    if (status == 'cancelled') return MyState.cancelled;
    final over = isOver(now);
    return switch (myStatus) {
      // Checking out stays possible until two hours after the end
      'present' =>
        checkedOutAt != null || status != 'published' || now.isAfter(endsAt.add(const Duration(hours: 2)))
            ? MyState.attended
            : MyState.canCheckOut,
      'absent' => MyState.missed,
      'registered' =>
        over
            ? MyState.notRecorded
            : now.isBefore(startsAt.subtract(const Duration(minutes: 30)))
            ? MyState.signedUp
            : MyState.canCheckIn,
      'waitlisted' when !over => MyState.waiting,
      _ =>
        over
            ? MyState.over
            : !registrationOpen || !now.isBefore(startsAt)
            ? MyState.closed
            : isFull
            ? MyState.full
            : MyState.open,
    };
  }

  // Only for organisers
  bool get isDraft => status == 'draft';
  bool get canEdit => status == 'draft' || status == 'published';
  bool canPublish(DateTime now) => isDraft && now.isBefore(startsAt);
  bool canComplete(DateTime now) => status == 'published' && !now.isBefore(endsAt);
  bool get canArchive => status == 'completed' || status == 'cancelled';
  bool canShowCheckIn(DateTime now) =>
      status == 'published' && !now.isBefore(startsAt.subtract(const Duration(minutes: 30))) && !now.isAfter(endsAt);
  bool canShowCheckOut(DateTime now) =>
      status == 'published' && !now.isBefore(startsAt) && !now.isAfter(endsAt.add(const Duration(hours: 2)));

  /// One word for lists: the status, and for a published outing where it is in time.
  String label(DateTime now) => switch (status) {
    'draft' => 'Draft',
    'completed' => 'Done',
    'cancelled' => 'Cancelled',
    'archived' => 'Archived',
    _ when !now.isBefore(endsAt) => 'Close it',
    _ when !now.isBefore(startsAt) => 'Happening now',
    _ => 'Published',
  };

  List<Guest> get guests => [for (final x in json['roster'] as List? ?? const []) Guest(x as Json)];
  List<LogLine> get timeline => steps(json['timeline']);
}

/// Somebody who signed up for an outing.
class Guest {
  const Guest(this.json);
  final Json json;

  String get id => json['attendance_id'] as String;
  String get userId => json['user_id'] as String;
  String get name => '${json['first_name']} ${json['last_name']}';
  String? get phone => filled(json['phone_number']);
  String? get email => filled(json['email']);
  String get status => json['attendance_status'] as String;
  DateTime? get checkedInAt => instant(json['check_in_time']);
  DateTime? get checkedOutAt => instant(json['check_out_time']);
  double get hours => number(json['hours_logged']) ?? 0;
  String? get remarks => filled(json['admin_remarks']);

  static String statusText(String status) => switch (status) {
    'registered' => 'Signed up',
    'waitlisted' => 'Waitlist',
    'present' => 'Present',
    'absent' => 'Absent',
    _ => 'Withdrew',
  };
}

/// One line of a history.
typedef LogLine = ({String what, String? who, DateTime at});

List<LogLine> steps(Object? list) => [
  for (final x in (list as List? ?? const []).cast<Json>())
    if (instant(x['timestamp']) case final at?)
      (
        what: _stepText('${x['action']}'),
        who: filled([x['first_name'] ?? x['actor_first_name'], x['last_name'] ?? x['actor_last_name']].nonNulls.join(' ')),
        at: at,
      ),
];

/// The words of the server's log, as people say them.
const _words = {
  'Event created as Draft': 'Draft written',
  'Event Published': 'Published',
  'Event details manually updated by admin': 'Details changed',
  'Event Completed': 'Closed as done',
  'Event Cancelled': 'Cancelled',
  'Event Archived': 'Archived',
  'Volunteer registration completed': 'Signed up',
  'Volunteer joined the waitlist': 'Joined the waitlist',
  'Volunteer moved from the waitlist to registered': 'Got a place from the waitlist',
  'Volunteer withdrew from event': 'Withdrew',
  'Volunteer checked in via QR': 'Checked in',
  'Volunteer checked out via QR': 'Checked out',
  'Volunteer checked in by sound': 'Checked in by saying hi',
  'Volunteer checked out by sound': 'Checked out by saying hi',
  'Check-in QR Generated': 'Check-in code shown',
  'Checkout QR Generated': 'Check-out code shown',
  'Attendance updated': 'Attendance corrected',
  'Task created and assigned': 'Task given',
  'Task details updated': 'Details changed',
  'Assignee updated status to in_progress': 'Started',
  'Assignee updated status to pending_verification': 'Sent for checking',
  'Task status changed to assigned': 'Sent back to the start',
  'Task status changed to in_progress': 'Sent back to work on',
  'Task status changed to pending_verification': 'Waiting to be checked',
  'Task status changed to cancelled': 'Cancelled',
};

/// The server writes: Earned the "Century Club" badge! 🎉
String badgeName(String action) => RegExp('"(.+)"').firstMatch(action)?[1] ?? '';

String _stepText(String action) =>
    _words[action] ??
    (action.startsWith('Admin manually updated attendance')
        ? 'Attendance corrected'
        : action.startsWith('Task verified and completed')
        ? action.replaceFirst('Task verified and completed. Awarded', 'Done. Counted:')
        : action.startsWith('Earned the ')
        ? 'Earned the badge ${badgeName(action)}'
        : action);
