import 'models.dart';
import 'outings.dart';

enum TaskStatus {
  assigned('To do'),
  inProgress('Started'),
  pendingVerification('Being checked'),
  completed('Done'),
  cancelled('Cancelled');

  const TaskStatus(this.label);
  final String label;

  /// The name the server uses.
  String get key => switch (this) {
    inProgress => 'in_progress',
    pendingVerification => 'pending_verification',
    _ => name,
  };
  static TaskStatus of(Object? key) => values.firstWhere((x) => x.key == key, orElse: () => assigned);
  bool get isClosed => this == completed || this == cancelled;
}

/// A piece of work for one person, for example a poster before an outing.
class SevaTask {
  const SevaTask(this.json);
  final Json json;

  String get id => json['task_id'] as String;
  String get title => json['title'] as String;
  String? get description => filled(json['description']);
  TaskStatus get status => TaskStatus.of(json['status']);
  DateTime? get deadline => instant(json['deadline']);
  double get hours => number(json['hours_awarded']) ?? 0;
  bool get isPublic => json['is_public'] as bool? ?? false;
  String? get eventId => json['event_id'] as String?;
  String? get eventTitle => filled(json['event_title']);
  String get assigneeId => json['assigned_to'] as String;
  String get assignee => '${json['assignee_first']} ${json['assignee_last']}';
  String? get creator => filled([json['creator_first'], json['creator_last']].nonNulls.join(' '));
  String? get workRemarks => filled(json['volunteer_remarks']);
  String? get reviewRemarks => filled(json['admin_remarks']);
  List<LogLine> get timeline => steps(json['timeline']);

  /// Whether this organiser may change and check it.
  bool get canManage => json['can_manage'] as bool? ?? false;
  bool isLate(DateTime now) => !status.isClosed && status != TaskStatus.pendingVerification && (deadline?.isBefore(now) ?? false);
}
