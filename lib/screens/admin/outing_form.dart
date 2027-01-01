import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/admin_api.dart';
import '../../data/models.dart';
import '../../data/outings.dart';
import '../../widgets/common.dart';
import '../../widgets/form.dart';
import '../../widgets/page.dart';
import 'admin_outings.dart';

/// Writes a new outing, or changes one.
class OutingForm extends StatefulWidget {
  const OutingForm({super.key, this.event, this.isCopy = false});
  final Event? event;

  /// A new one that starts with the words of [event].
  final bool isCopy;

  @override
  State<OutingForm> createState() => _OutingFormState();
}

class _OutingFormState extends State<OutingForm> with ServerForm {
  late final _old = widget.isCopy ? null : widget.event;
  late String _category = widget.event?.category ?? 'Other';
  late DateTime? _day = _old?.date;
  late String? _start = widget.event?.startTime, _end = widget.event?.endTime;
  late DateTime? _deadline = _old?.deadline;
  bool _hasMore = false;

  @override
  void initState() {
    super.initState();
    final from = widget.event;
    text('title', from?.title ?? '');
    text('description', from?.description ?? '');
    text('location_name', from?.place ?? '');
    text('location_address', from?.address ?? '');
    text('google_maps_link', from?.mapLink ?? '');
    text('contact_person_name', from?.contactName ?? '');
    text('contact_person_phone', from?.contactPhone ?? '');
    text('volunteers_needed', '${from?.needed ?? ''}');
    text('min_volunteers', from == null || from.minimum == 1 ? '' : '${from.minimum}');
    text('max_volunteers', '${from?.maximum ?? ''}');
    _hasMore = from != null && (from.minimum > 1 || from.mapLink != null || from.contactName != null || _deadline != null);
  }

  Map<String, String?> _checks() {
    final needed = int.tryParse(value('volunteers_needed')) ?? 0;
    final least = int.tryParse(value('min_volunteers')), most = int.tryParse(value('max_volunteers'));
    final start = _day == null || _start == null ? null : inIndia(_day!, _start!);
    final moved = start != _old?.startsAt;
    final link = Uri.tryParse(value('google_maps_link'));
    return {
      'title': value('title').isEmpty ? 'Please give it a name.' : null,
      'event_date': _day == null ? 'Please choose the day.' : null,
      'start_time': _start == null
          ? 'Please choose.'
          : moved && start != null && start.isBefore(DateTime.now())
          ? 'This is in the past.'
          : null,
      'end_time': _end == null
          ? 'Please choose.'
          : _start != null && _end!.compareTo(_start!) <= 0
          ? 'This is before the start.'
          : null,
      'location_name': value('location_name').isEmpty ? 'Please enter the place.' : null,
      'location_address': value('location_address').isEmpty ? 'Please enter the address.' : null,
      'volunteers_needed': needed < 1 ? 'Please enter how many you need.' : null,
      'max_volunteers': most != null && most < needed ? 'This is less than you need.' : null,
      'min_volunteers': least != null && least > needed ? 'This is more than you need.' : null,
      'registration_deadline': _deadline != null && start != null && !_deadline!.isBefore(start) ? 'This must be before the start.' : null,
      'google_maps_link': value('google_maps_link').isEmpty || (link != null && link.scheme.startsWith('http') && link.host.isNotEmpty)
          ? null
          : 'Please paste the whole link.',
    };
  }

  Future<void> _save() async {
    final api = Services.of(context).api, navigator = Navigator.of(context), messenger = ScaffoldMessenger.of(context);
    final checks = _checks();
    // A problem must not hide behind "More"
    if (const ['min_volunteers', 'registration_deadline', 'google_maps_link'].any((x) => checks[x] != null)) _hasMore = true;
    final old = _old;
    Event? event;
    final saved = await submit(checks, () async {
      event = await api.saveEvent({
        'title': value('title'),
        'description': value('description'),
        'category': _category,
        'event_date': isoDay(_day!),
        'start_time': _start,
        'end_time': _end,
        'location_name': value('location_name'),
        'location_address': value('location_address'),
        'google_maps_link': optional('google_maps_link'),
        'contact_person_name': optional('contact_person_name'),
        'contact_person_phone': optional('contact_person_phone'),
        'volunteers_needed': int.parse(value('volunteers_needed')),
        'min_volunteers': int.tryParse(value('min_volunteers')) ?? 1,
        'max_volunteers': int.tryParse(value('max_volunteers')),
        'registration_deadline': _deadline?.toIso8601String(),
      }, id: old?.id);
    });
    if (!saved) return;
    if (old != null) {
      say(messenger, 'Saved.');
      navigator.pop();
    } else {
      say(messenger, 'The draft is saved. Publish it when everything is right.');
      navigator.pushReplacement(MaterialPageRoute<void>(builder: (_) => AdminOutingScreen(event!.id))).ignore();
    }
  }

  Future<void> _pickDay() async {
    FocusScope.of(context).unfocus();
    final today = indianClock(DateTime.now()), first = DateTime(today.year, today.month, today.day);
    final day = _day;
    final picked = await showDatePicker(
      context: context,
      initialDate: day == null || day.isBefore(first) ? first : day,
      firstDate: first,
      lastDate: DateTime(today.year + 2, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() => _day = picked);
      clearError('event_date');
    }
  }

  Future<void> _pickTime(bool start) async {
    FocusScope.of(context).unfocus();
    final picked = await pickTime(context, (start ? _start : _end) ?? (start ? '09:00' : '12:00'));
    if (picked != null && mounted) {
      setState(() => start ? _start = picked : _end = picked);
      clearError(start ? 'start_time' : 'end_time');
    }
  }

  @override
  Widget build(BuildContext context) => FormPage(
    scroll: scroll,
    header: const Align(alignment: Alignment.centerLeft, child: BackArrow()),
    footer: AppButton(_old == null ? 'Save the draft' : 'Save', busy: busy, onTap: _save),
    children: [
      PageTitle(_old == null ? 'New outing' : 'Change the outing'),
      const SizedBox(height: 20),
      ?problemNotice,
      field('title', 'Name', hint: 'Beach cleaning at Juhu'),
      Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: PickerField(
          label: 'Day',
          value: _day == null ? null : weekdayText(_day!),
          hint: 'Choose a day',
          error: errors['event_date'],
          onTap: _pickDay,
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            for (final start in const [true, false])
              Expanded(
                child: PickerField(
                  label: start ? 'From' : 'To',
                  value: switch (start ? _start : _end) {
                    final String x => clockText(x),
                    _ => null,
                  },
                  icon: Icons.schedule_rounded,
                  error: errors[start ? 'start_time' : 'end_time'],
                  onTap: () => _pickTime(start),
                ),
              ),
          ],
        ),
      ),
      field('location_name', 'Place', hint: 'Juhu beach, main gate'),
      field('location_address', 'Address', lines: 2, maxLength: 500),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Expanded(child: _count('volunteers_needed', 'People needed')),
          Expanded(child: _count('max_volunteers', 'Most people', hint: 'No limit')),
        ],
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Choices(label: 'What kind of work?', options: categories, chosen: {_category}, onTap: (x) => setState(() => _category = x)),
      ),
      field('description', 'What will you do there?', hint: 'And what should people bring?', lines: 4, maxLength: 5000),
      if (!_hasMore)
        Align(
          alignment: Alignment.centerLeft,
          child: TextLink('Contact, map link, last day to sign up…', onTap: () => setState(() => _hasMore = true)),
        )
      else ...[
        field('contact_person_name', 'Whom to call (optional)', capitals: TextCapitalization.words, maxLength: 100),
        field('contact_person_phone', 'Their number (optional)', keyboard: TextInputType.phone, maxLength: 20),
        field(
          'google_maps_link',
          'Link to the map (optional)',
          keyboard: TextInputType.url,
          capitals: TextCapitalization.none,
          maxLength: 2000,
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: PickerField(
            label: 'Sign up until (optional)',
            value: _deadline == null ? null : momentText(_deadline!),
            hint: 'Until it starts',
            error: errors['registration_deadline'],
            onTap: () async {
              FocusScope.of(context).unfocus();
              final picked = await pickMoment(context, _deadline, last: _day);
              if (picked != null && mounted) {
                setState(() => _deadline = picked);
                clearError('registration_deadline');
              }
            },
            onClear: () => setState(() {
              _deadline = null;
              errors.remove('registration_deadline');
            }),
          ),
        ),
        _count('min_volunteers', 'Fewest people (optional)', hint: '1'),
      ],
    ],
  );

  Widget _count(String key, String label, {String? hint}) =>
      field(key, label, hint: hint, keyboard: TextInputType.number, maxLength: 5, formatters: [FilteringTextInputFormatter.digitsOnly]);
}

Future<String?> pickTime(BuildContext context, String start) async {
  final parts = start.split(':').map(int.parse).toList();
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: parts[0], minute: parts[1]),
  );
  return picked == null ? null : isoTime(picked.hour, picked.minute);
}

/// A day and then a time, both as clocks in India show them.
Future<DateTime?> pickMoment(BuildContext context, DateTime? current, {DateTime? last}) async {
  final today = indianClock(DateTime.now()), first = DateTime(today.year, today.month, today.day);
  final end = last == null || last.isBefore(first) ? DateTime(today.year + 2, 12, 31) : DateTime(last.year, last.month, last.day);
  final shown = current == null ? first : indianClock(current);
  final start = DateTime(shown.year, shown.month, shown.day);
  final day = await showDatePicker(
    context: context,
    initialDate: start.isBefore(first) || start.isAfter(end) ? first : start,
    firstDate: first,
    lastDate: end,
  );
  if (day == null || !context.mounted) return null;
  final time = await pickTime(context, current == null ? '18:00' : isoTime(shown.hour, shown.minute));
  return time == null ? null : inIndia(day, time);
}
