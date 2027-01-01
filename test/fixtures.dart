import 'dart:convert';

import 'package:humbloo/data/models.dart';

import 'support.dart';

/// An outing that starts [startsIn] from now, as the server describes it to members and organisers.
Json event(
  String id,
  String title,
  Duration startsIn, {
  Duration length = const Duration(hours: 3),
  String status = 'published',
  String? mine,
  bool full = false,
  bool open = true,
  Json more = const {},
}) {
  final start = indianClock(DateTime.now().add(startsIn));
  // An outing stays on one day
  final end = start.add(length).day == start.day ? start.add(length) : DateTime.utc(start.year, start.month, start.day, 23, 59);
  return {
    'event_id': id,
    'title': title,
    'description': 'We meet at the main gate. Gloves and bags are there.\nPlease bring a bottle of water and a cap.',
    'category': 'Other',
    'event_date': isoDay(start),
    'start_time': '${isoTime(start.hour, start.minute)}:00',
    'end_time': '${isoTime(end.hour, end.minute)}:00',
    'location_name': 'Juhu beach, main gate',
    'location_address': 'Juhu Tara Road, Mumbai',
    'google_maps_link': null,
    'contact_person_name': 'Meera Iyer',
    'contact_person_phone': '9820012345',
    'volunteers_needed': 20,
    'min_volunteers': 1,
    'max_volunteers': 25,
    'registration_deadline': null,
    'status': status,
    'registration_open': open,
    'is_full': full,
    'can_withdraw': mine == 'registered' || mine == 'waitlisted',
    'current_registrations': full ? 25 : 14,
    'volunteers_registered': 14,
    'user_registration_status': mine,
    'check_in_time': null,
    'check_out_time': null,
    'hours_logged': '0.00',
    'completed_at': null,
    ...more,
  };
}

Json guest(String id, String first, String last, String status, {String hours = '0.00', String? remarks}) => {
  'attendance_id': 'a$id',
  'attendance_status': status,
  'check_in_time': status == 'present' ? ago(const Duration(minutes: 70)) : null,
  'check_out_time': null,
  'hours_logged': hours,
  'admin_remarks': remarks,
  'registered_at': ago(const Duration(days: 3)),
  'user_id': id,
  'first_name': first,
  'last_name': last,
  'email': '${first.toLowerCase()}@example.com',
  'phone_number': '9820011111',
};

Json log(String action, String first, Duration before) => {
  'log_id': action,
  'action': action,
  'timestamp': ago(before),
  'first_name': first,
  'last_name': 'Iyer',
};

String ago(Duration time) => DateTime.now().subtract(time).toUtc().toIso8601String();
String ahead(Duration time) => DateTime.now().add(time).toUtc().toIso8601String();

Json task(String id, String title, String status, {String to = 'u1', bool canManage = true, Json more = const {}}) => {
  'task_id': id,
  'event_id': 'e1',
  'created_by': 'u9',
  'assigned_to': to,
  'title': title,
  'description': 'A4, two colours, with the day and the place in large letters.',
  'deadline': ahead(const Duration(days: 3)),
  'status': status,
  'is_public': false,
  'volunteer_remarks': null,
  'admin_remarks': null,
  'hours_awarded': '2.50',
  'event_title': 'Beach cleaning at Juhu',
  'creator_first': 'Meera',
  'creator_last': 'Iyer',
  'assignee_first': to == 'u1' ? 'Asha' : 'Ravi',
  'assignee_last': to == 'u1' ? 'Rao' : 'Kulkarni',
  'can_manage': canManage,
  'timeline': [log('Task created and assigned', 'Meera', const Duration(days: 1))],
  ...more,
};

Json member(String id, String first, String last, String hours, {bool active = true, Json more = const {}}) => {
  'user_id': id,
  'role': 'volunteer',
  'first_name': first,
  'last_name': last,
  'email': '${first.toLowerCase()}@example.com',
  'phone_number': '9820011111',
  'city': 'Mumbai',
  'created_at': '2026-08-14T08:30:00.000Z',
  'is_active': active,
  'total_hours_served': hours,
  ...more,
};

final profile = {
  'first_name': 'Asha',
  'last_name': 'Rao',
  'email': 'asha@example.com',
  'phone_number': '9876543210',
  'date_of_birth': '2006-03-15',
  'gender': 'Female',
  'blood_group': 'O+',
  'residential_address': null,
  'city': 'Mumbai',
  'state': 'Maharashtra',
  'pincode': '400071',
  'emergency_contact_name': 'Lata Rao',
  'emergency_contact_relation': 'Mother',
  'emergency_contact_number': '+91 9876500000',
  'medical_conditions': null,
  'education_level': 'SY BCom',
  'college_name': 'VES College',
  'profession': null,
  'skills': ['Teaching', 'Cooking'],
  'languages_spoken': ['Hindi'],
  'interested_activities': ['Education'],
  'created_at': '2026-08-14T08:30:00.000Z',
};

/// A code as the server signs it. Only the content matters here.
String qrToken(String action) =>
    'x.${base64Url.encode(utf8.encode(jsonEncode({'eventId': 'e1', 'action': action}))).replaceAll('=', '')}.y';

/// A server with something on every page of a member.
FakeServer memberServer() {
  final fake = FakeServer();
  final outings = [
    event('e1', 'Beach cleaning at Juhu', const Duration(minutes: 20), mine: 'registered', more: {'can_withdraw': false}),
    event(
      'e2',
      'Reading with children',
      const Duration(days: 6),
      more: {'category': 'Teaching & Mentorship', 'registration_deadline': ahead(const Duration(days: 4))},
    ),
    event('e3', 'Painting the school wall', const Duration(days: 9), full: true, more: {'category': 'Wall Painting'}),
    event('e4', 'Serving food at the camp', const Duration(days: 12), mine: 'waitlisted', full: true),
    event('e5', 'Sorting books for the library', const Duration(days: 16), mine: 'registered'),
    event(
      'e0',
      'Evening study group',
      const Duration(days: -9),
      status: 'completed',
      mine: 'present',
      more: {
        'hours_logged': '2.50',
        'check_in_time': ago(const Duration(days: 9)),
        'check_out_time': ago(const Duration(days: 9, hours: -2, minutes: -30)),
      },
    ),
  ];
  final tasks = [
    task('t1', 'Design the poster', 'assigned'),
    task(
      't2',
      'Collect the gloves',
      'in_progress',
      more: {'deadline': ago(const Duration(days: 1)), 'admin_remarks': 'Please take the larger ones, too.'},
    ),
    task('t3', 'Write to the school', 'completed'),
    task('t4', 'Take photos of the day', 'in_progress', to: 'u2', more: {'is_public': true}),
  ];
  fake.answers.addAll({
    '/volunteer/events': (_) => ok(outings),
    '/volunteer/tasks': (_) => ok(tasks, tasks.length),
    for (final x in tasks) '/volunteer/tasks/${x['task_id']}': (_) => ok(x),
    '/volunteer/profile': (_) => ok(profile),
    '/volunteer/certificates': (_) => ok([
      {
        'certificate_id': '5f0c2b1e-0000-4000-8000-000000000001',
        'type': 'event',
        'hours_credited': '2.50',
        'issued_at': '2026-12-20T08:30:00.000Z',
        'description': 'for giving <strong>2.5 hours</strong> of service at <strong>Evening study group</strong> and helping children to learn with joy &amp; patience.',
        'event_title': 'Evening study group',
        'event_date': '2026-12-20',
        'first_name': 'Asha',
        'last_name': 'Rao',
      },
      {
        'certificate_id': '7a0c2b1e-0000-4000-8000-000000000002',
        'type': 'master',
        'hours_credited': '61.00',
        'issued_at': '2026-12-22T08:30:00.000Z',
        'description': 'for completing <strong>61 hours</strong> of selfless service.',
        'event_title': null,
        'event_date': null,
        'first_name': 'Asha',
        'last_name': 'Rao',
      },
    ]),
    '/volunteer/leaderboard': (_) => ok([
      for (final (i, (name, initial, hours)) in const [
        ('Ravi', 'K', '72.00'), ('Meera', 'I', '55.50'), ('Asha', 'R', '38.50'), ('Kabir', 'S', '21.00'), ('Zoya', 'N', '4.25'), //
      ].indexed)
        {'first_name': name, 'last_name_initial': initial, 'group_tag': 'Global', 'total_hours': hours, 'is_me': i == 2},
    ]),
    '/volunteer/feed': (_) => ok([
      {...log('Earned the "Century Club" badge! 🎉', 'Ravi', const Duration(hours: 5)), 'last_name_initial': 'K', 'event_title': null},
      {...log('Event Published', 'Meera', const Duration(days: 1)), 'last_name_initial': 'I', 'event_title': 'Reading with children'},
    ]),
  });
  return fake;
}

/// A server with something on every page of an organiser.
FakeServer adminServer({String? level}) {
  final fake = FakeServer(role: 'admin', level: level);
  final roster = [
    guest('u2', 'Ravi', 'Kulkarni', 'present'),
    guest('u3', 'Zoya', 'Nair', 'registered'),
    guest('u4', 'Kabir', 'Shaikh', 'registered', remarks: 'Comes at ten'),
    guest('u5', 'Tara', 'Menon', 'waitlisted'),
  ];
  final events = {
    'e1': event('e1', 'Beach cleaning at Juhu', const Duration(minutes: -40)),
    'e2': event('e2', 'Reading with children', const Duration(days: 6), more: {'category': 'Teaching & Mentorship'}),
    'e3': event('e3', 'Painting the school wall', const Duration(days: 9), status: 'draft'),
    'e4': event('e4', 'Serving food at the camp', const Duration(days: -2)),
  };
  final tasks = {
    't1': task('t1', 'Design the poster', 'pending_verification', to: 'u2', more: {'volunteer_remarks': 'Here it is: example.org/poster'}),
    't2': task('t2', 'Collect the gloves', 'assigned', to: 'u2', more: {'deadline': null}),
  };
  fake.answers.addAll({
    '/admin/dashboard-stats': (_) => ok({
      'overview': {
        'total_active_volunteers': 128,
        'new_volunteers_this_month': 9,
        'total_seva_hours': '1864.50',
        'total_completed_events': 42,
        'upcoming_published_events': 3,
        'events_awaiting_completion': 1,
        'action_required_drafts': 2,
      },
      'topVolunteers': [
        {'user_id': 'u2', 'first_name': 'Ravi', 'last_name': 'Kulkarni', 'total_hours_logged': '72.00', 'total_activities_attended': '19'},
        {'user_id': 'u3', 'first_name': 'Zoya', 'last_name': 'Nair', 'total_hours_logged': '55.50', 'total_activities_attended': '14'},
      ],
      'upcomingEvents': [
        for (final x in [events['e1']!, events['e2']!])
          {
            for (final key in ['event_id', 'title', 'event_date', 'start_time', 'volunteers_needed']) key: x[key],
            'current_registered_count': 14,
          },
      ],
      'recentActivity': [
        {
          'log_id': 'l1',
          'timestamp': ago(const Duration(minutes: 70)),
          'actor_first_name': 'Ravi',
          'actor_last_name': 'Kulkarni',
          'event_title': 'Beach cleaning at Juhu',
          'action': 'Volunteer checked in via QR',
        },
      ],
    }),
    '/admin/events': (_) => ok(events.values.toList(), events.length),
    'POST /admin/events': (body) => (
      201,
      {
        'success': true,
        'data': {...events['e3']!, ...body, 'event_id': 'e3', 'status': 'draft'},
      },
    ),
    for (final MapEntry(:key, :value) in events.entries)
      '/admin/events/$key': (_) => ok({
        ...value,
        'roster': key == 'e3' ? <Json>[] : roster,
        'timeline': [
          log('Event Published', 'Meera', const Duration(days: 4)),
          log('Event created as Draft', 'Meera', const Duration(days: 5)),
        ],
      }),
    '/admin/events/e1/qr-token': (_) => ok({'type': 'checkin', 'token': qrToken('checkin'), 'refreshIntervalMs': 25000}),
    '/admin/tasks': (_) => ok(tasks.values.toList(), tasks.length),
    for (final MapEntry(:key, :value) in tasks.entries) '/admin/tasks/$key': (_) => ok(value),
    '/admin/admins': (_) => ok([
      {'user_id': 'u1', 'first_name': 'Asha', 'last_name': 'Rao', 'role': 'admin'},
    ]),
    '/admin/volunteers': (_) => ok([member('u2', 'Ravi', 'Kulkarni', '72.00'), member('u3', 'Zoya', 'Nair', '55.50')], 2),
    '/admin/volunteers/u2': (_) => ok(
      member(
        'u2',
        'Ravi',
        'Kulkarni',
        '72.00',
        more: {
          ...profile,
          'first_name': 'Ravi',
          'last_name': 'Kulkarni',
          'total_activities_count': '19',
          'is_restricted': level == 'coordinator',
          'attendance_history': [
            {
              'attendance_id': 'a1',
              'status': 'present',
              'hours_logged': '3.00',
              'event_id': 'e0',
              'title': 'Evening study group',
              'event_date': '2026-12-20',
              'event_status': 'completed',
              'event_is_deleted': false,
            },
          ],
        },
      ),
    ),
  });
  return fake;
}
