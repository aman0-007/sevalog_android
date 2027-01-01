import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/admin_api.dart';
import '../../data/models.dart';
import '../../data/outings.dart';
import '../../links.dart';
import '../../widgets/common.dart';
import '../../widgets/page.dart';

/// Corrects one person by hand, for example when a phone was empty.
class AttendanceSheet extends StatefulWidget {
  const AttendanceSheet({super.key, required this.event, required this.guest, required this.onPerson});
  final Event event;
  final Guest guest;
  final VoidCallback onPerson;

  @override
  State<AttendanceSheet> createState() => _AttendanceSheetState();
}

class _AttendanceSheetState extends State<AttendanceSheet> {
  late String _status = widget.guest.status;
  late final _hours = TextEditingController(text: widget.guest.hours > 0 ? hoursText(widget.guest.hours) : '');
  late final _words = TextEditingController(text: widget.guest.remarks);
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _hours.dispose();
    _words.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final guest = widget.guest, typed = _hours.text.trim().replaceAll(',', '.');
    final hours = double.tryParse(typed);
    if (_status == 'present' && typed.isNotEmpty && (hours == null || hours < 0 || hours > 24)) {
      setState(() => _error = 'Please enter hours from 0 to 24.');
      return;
    }
    final words = _words.text.trim();
    final changes = {
      if (_status != guest.status) 'status': _status,
      if (_status == 'present' && hours != null && hours != guest.hours) 'hours_logged': hours,
      if (words != (guest.remarks ?? '')) 'admin_remarks': words,
    };
    final navigator = Navigator.of(context);
    if (changes.isEmpty) return navigator.pop();
    setState(() => _busy = true);
    final worked = await act(
      context,
      () => Services.of(context).api.saveAttendance(widget.event.id, guest.id, changes),
      done: '${guest.name}: saved.',
    );
    if (worked) {
      navigator.pop();
    } else if (mounted) {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final guest = widget.guest, event = widget.event;
    final isOpen = event.status == 'published';
    final started = !DateTime.now().isBefore(event.startsAt.subtract(const Duration(minutes: 30)));
    final tookPlace = isOpen || event.json['completed_at'] != null;
    final options = [
      if (started && tookPlace) 'present',
      if (isOpen) 'registered',
      if (started) 'absent',
      if (isOpen && !started) 'waitlisted',
      'withdrawn',
    ];
    // What it is now can always be seen
    if (!options.contains(guest.status)) options.insert(0, guest.status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageTitle(guest.name),
        if (guest.checkedInAt case final at?)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              ['Came ${momentText(at)}', if (guest.checkedOutAt case final out?) 'left ${momentText(out)}'].join(', '),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: 18),
        Choices(
          label: 'Attendance',
          options: [for (final x in options) Guest.statusText(x)],
          chosen: {Guest.statusText(_status)},
          onTap: (label) => setState(() => _status = options.firstWhere((x) => Guest.statusText(x) == label)),
        ),
        const SizedBox(height: 18),
        if (_status == 'present') ...[
          AppField(
            label: 'Hours',
            controller: _hours,
            error: _error,
            help: 'Leave it empty to count the time of the outing.',
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _error == null ? null : setState(() => _error = null),
          ),
          const SizedBox(height: 18),
        ],
        AppField(label: 'Note (optional)', controller: _words, maxLength: 1000, capitals: TextCapitalization.sentences, last: true),
        const SizedBox(height: 22),
        AppButton('Save', busy: _busy, onTap: _save),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 24,
          children: [
            if (guest.phone != null)
              TextLink(
                'Call',
                onTap: () => openPage(Uri(scheme: 'tel', path: guest.phone)),
              ),
            TextLink(
              'See the person',
              onTap: () {
                Navigator.pop(context);
                widget.onPerson();
              },
            ),
          ],
        ),
      ],
    );
  }
}
