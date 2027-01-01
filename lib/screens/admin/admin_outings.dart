import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/admin_api.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../data/outings.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/outing_parts.dart';
import '../../widgets/page.dart';
import '../home.dart';
import '../tasks.dart';
import 'attendance_sheet.dart';
import 'code_screen.dart';
import 'members.dart';
import 'outing_form.dart';
import 'task_form.dart';

enum OutingFilter {
  open('Published', 'published'),
  drafts('Drafts', 'draft'),
  done('Done', 'completed'),
  cancelled('Cancelled', 'cancelled'),
  all('All', null);

  const OutingFilter(this.label, this.status);
  final String label;
  final String? status;
}

Color? _labelColor(String label) => switch (label) {
  'Close it' => Brand.sand,
  'Happening now' || 'Done' => Brand.mint,
  'Cancelled' => Brand.peach,
  _ => null,
};

class AdminOutings extends StatefulWidget {
  const AdminOutings({super.key, required this.filter, required this.onFilter});
  final OutingFilter filter;
  final ValueChanged<OutingFilter> onFilter;

  @override
  State<AdminOutings> createState() => _AdminOutingsState();
}

class _AdminOutingsState extends State<AdminOutings> {
  static const _more = 50;
  String _search = '';
  int _limit = _more;

  @override
  Widget build(BuildContext context) {
    final filter = widget.filter, search = _search, limit = _limit;
    return LoadPage(
      isTab: true,
      title: 'Outings',
      question: (filter, search, limit),
      action: RoundButton(Icons.add_rounded, label: 'New outing', bright: true, onTap: () => open<void>(context, const OutingForm())),
      load: () => Services.of(context).api.events(
        search: search,
        status: filter.status,
        // What comes first is on top, except in a list of the past
        sortOrder: filter == OutingFilter.open || filter == OutingFilter.drafts ? 'ASC' : 'DESC',
        limit: limit,
      ),
      top: [
        SearchField(label: 'Search', onSearch: (x) => setState(() => _search = x)),
        Segments(options: {for (final x in OutingFilter.values) x: x.label}, value: filter, onTap: widget.onFilter),
      ],
      builder: (context, rows) {
        final now = DateTime.now();
        return [
          for (final event in rows.items)
            CardRow(
              title: event.title,
              lines: [event.time, event.place],
              leading: DateTile(event.date, bright: event.status == 'published'),
              below: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (event.label(now) != 'Published' || filter == OutingFilter.all)
                    Tag(event.label(now), color: _labelColor(event.label(now))),
                  Tag('${event.signedUp} of ${event.maximum ?? event.needed}'),
                ],
              ),
              onTap: () => open<void>(context, AdminOutingScreen(event.id)),
            ),
          if (rows.items.isEmpty) Nothing(search.isEmpty ? 'Nothing here.' : 'Nothing found for “$search”.'),
          if (rows.total > rows.items.length) AppButton('Show more', kind: ButtonKind.quiet, onTap: () => setState(() => _limit += _more)),
        ];
      },
    );
  }
}

/// One outing with everybody who signed up.
class AdminOutingScreen extends StatelessWidget {
  const AdminOutingScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final api = Services.of(context).api;
    return LoadPage(
      load: () async {
        final (event, tasks) = await both(api.event(id), api.tasks(eventId: id, limit: 100));
        return (event: event, tasks: tasks.items);
      },
      builder: (context, data) {
        final event = data.event, now = DateTime.now();
        final groups = {
          for (final status in const ['present', 'registered', 'waitlisted', 'absent', 'withdrawn'])
            status: event.guests.where((x) => x.status == status).toList(),
        }..removeWhere((_, list) => list.isEmpty);
        final coming = event.guests.where((x) => x.status == 'registered' || x.status == 'present').length;
        return [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Tag(event.label(now), color: _labelColor(event.label(now))),
              Tag(event.category),
            ],
          ),
          const SizedBox(height: 12),
          PageTitle(event.title),
          const SizedBox(height: 18),
          if (event.isDraft && !event.canPublish(now)) ...[
            const Notice('The start of this draft has passed. Choose a new day before you publish it.'),
            const SizedBox(height: 14),
          ],
          if (event.canComplete(now)) ...[
            const Notice('This outing is over. Check who was there, then close it: everybody who is still “Signed up” becomes “Absent”.'),
            const SizedBox(height: 14),
          ],
          OutingFacts(
            event,
            more: [
              Fact(
                Icons.group_outlined,
                '$coming signed up',
                '${event.needed} needed${event.maximum == null ? '' : ', ${event.maximum} places'}',
              ),
              if (event.deadline case final at?) Fact(Icons.timer_outlined, 'Sign up until', momentText(at)),
            ],
          ),
          if (event.description != null) TextBlock('What we do', event.description!),
          Heading(event.guests.isEmpty ? 'People' : 'People (${event.guests.length})'),
          if (event.guests.isEmpty) Nothing(event.isDraft ? 'People can sign up once it is published.' : 'Nobody has signed up yet.'),
          for (final MapEntry(:key, :value) in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 8),
              child: Text('${Guest.statusText(key)} · ${value.length}', style: Theme.of(context).textTheme.bodySmall),
            ),
            for (final guest in value)
              CardRow(
                title: guest.name,
                lines: [
                  if (guest.hours > 0)
                    '${hoursText(guest.hours)} hours'
                  else if (guest.checkedInAt != null)
                    'Since ${momentText(guest.checkedInAt!)}'
                  else
                    guest.phone,
                  guest.remarks,
                ],
                onTap: () => openSheet<void>(
                  context,
                  AttendanceSheet(event: event, guest: guest, onPerson: () => open<void>(context, MemberScreen(guest.userId))),
                ),
              ),
          ],
          Heading(
            'Tasks',
            action: 'Give a task',
            onTap: () => open<void>(context, TaskForm(event: event)),
          ),
          for (final task in data.tasks) TaskRow(task, showPerson: true, onTap: () => open<void>(context, TaskScreen(task.id))),
          if (data.tasks.isEmpty) Text('None yet, for example a poster or the shopping.', style: Theme.of(context).textTheme.bodySmall),
          const Heading('More'),
          ..._actions(context, event, now),
          if (event.timeline.isNotEmpty) HistoryList(event.timeline),
        ];
      },
      footer: (context, data) {
        final event = data.event, now = DateTime.now();
        final buttons = [
          if (event.canPublish(now))
            ActButton(
              'Publish it',
              kind: ButtonKind.accent,
              question: 'Publish it?',
              explanation: 'Everybody can see it and sign up.',
              work: () => api.moveEvent(id, 'publish'),
              done: 'It is published.',
            ),
          if (event.canShowCheckIn(now) || event.canShowCheckOut(now))
            AppButton(
              'Show the code',
              kind: event.canComplete(now) ? ButtonKind.quiet : ButtonKind.accent,
              icon: Icons.qr_code_rounded,
              onTap: () => open<void>(context, CodeScreen(event)),
            ),
          if (event.canComplete(now))
            ActButton(
              'Close it',
              kind: ButtonKind.accent,
              question: 'Close this outing?',
              explanation:
                  'The hours are counted and everybody who was there gets a certificate. You can still correct single people later.',
              work: () => api.moveEvent(id, 'complete'),
              done: 'Closed. The hours count now.',
            ),
        ];
        return buttons.isEmpty ? null : Column(mainAxisSize: MainAxisSize.min, spacing: 10, children: buttons);
      },
    );
  }

  List<Widget> _actions(BuildContext context, Event event, DateTime now) {
    final api = Services.of(context).api;
    final buttons = [
      if (event.canEdit)
        AppButton(
          'Change the details',
          kind: ButtonKind.quiet,
          icon: Icons.edit_outlined,
          onTap: () => open<void>(context, OutingForm(event: event)),
        ),
      AppButton(
        'Write a similar one',
        kind: ButtonKind.quiet,
        icon: Icons.copy_rounded,
        onTap: () => open<void>(context, OutingForm(event: event, isCopy: true)),
      ),
      if (event.canEdit)
        ActButton(
          'Cancel the outing',
          kind: ButtonKind.quiet,
          icon: Icons.block_rounded,
          question: 'Cancel this outing?',
          explanation: 'It does not take place and nobody gets hours. This cannot be undone. Please tell the people who signed up.',
          work: () => api.moveEvent(id, 'cancel'),
          done: 'The outing is cancelled.',
        ),
      if (event.canArchive)
        ActButton(
          'Put it in the archive',
          kind: ButtonKind.quiet,
          icon: Icons.inventory_2_outlined,
          question: 'Put it in the archive?',
          explanation: 'Hours and certificates stay. It leaves the lists of open and finished outings.',
          work: () => api.moveEvent(id, 'archive'),
          done: 'It is in the archive.',
        ),
      ActButton(
        'Delete the outing',
        kind: ButtonKind.quiet,
        icon: Icons.delete_outline_rounded,
        question: 'Delete this outing?',
        explanation: event.status == 'published' ? 'It disappears for everybody who signed up.' : 'It disappears from every list.',
        work: () async {
          final navigator = Navigator.of(context);
          await api.deleteEvent(id);
          navigator.pop();
        },
        done: 'The outing is deleted.',
      ),
    ];
    return [for (final x in buttons) Padding(padding: const EdgeInsets.only(bottom: 10), child: x)];
  }
}
