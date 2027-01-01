import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/admin_api.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../data/tasks.dart';
import '../../links.dart';
import '../../theme.dart';
import '../../widgets/outing_parts.dart';
import '../../widgets/page.dart';
import '../home.dart';
import 'admin_outings.dart';
import 'members.dart';

/// What an organiser has to do next, and how things are going.
class AdminHome extends StatelessWidget {
  const AdminHome({super.key, required this.onOutings, required this.onTasks, required this.onMembers});
  final ValueChanged<OutingFilter> onOutings;
  final VoidCallback onTasks, onMembers;

  @override
  Widget build(BuildContext context) {
    final api = Services.of(context).api;
    return LoadPage(
      isTab: true,
      title: 'Hi ${api.sessions.value?.user.firstName ?? ''}!',
      load: () async {
        api.refreshUser().ignore();
        final (overview, waiting) = await both(api.overview(), api.tasks(status: TaskStatus.pendingVerification, limit: 1));
        return (overview: overview, waiting: waiting.total);
      },
      builder: (context, data) {
        final x = data.overview, text = Theme.of(context).textTheme, tone = context.tone;
        final toClose = x.count('events_awaiting_completion'), drafts = x.count('action_required_drafts'), waiting = data.waiting;
        final fresh = x.count('new_volunteers_this_month');
        return [
          _Hero(
            hours: x.hours,
            people: x.count('total_active_volunteers'),
            outings: x.count('total_completed_events'),
            onTap: () => openPage(statisticsPage),
          ),
          if (toClose + drafts + waiting > 0) ...[
            const Heading('Needs you'),
            if (toClose > 0)
              _Todo(
                toClose == 1 ? '1 outing is over' : '$toClose outings are over',
                'Check who was there and close it, so that the hours count.',
                () => onOutings(OutingFilter.open),
              ),
            if (waiting > 0)
              _Todo(
                waiting == 1 ? '1 task is waiting' : '$waiting tasks are waiting',
                'Somebody finished it. Please check the work.',
                onTasks,
              ),
            if (drafts > 0)
              _Todo(
                drafts == 1 ? '1 draft' : '$drafts drafts',
                'Nobody can see it until it is published.',
                () => onOutings(OutingFilter.drafts),
              ),
          ],
          Heading('Coming up', action: 'All', onTap: () => onOutings(OutingFilter.open)),
          for (final event in x.upcoming)
            CardRow(
              title: event.title,
              lines: ['From ${event.time}', '${event.signedUp} signed up, ${event.needed} needed'],
              leading: DateTile(event.date, bright: true),
              below: _Filling(event.needed == 0 ? 1 : event.signedUp / event.needed),
              onTap: () => open<void>(context, AdminOutingScreen(event.id)),
            ),
          if (x.upcoming.isEmpty) const Nothing('Nothing planned yet. Write the next outing!'),
          Heading('Most hours', action: fresh == 0 ? 'All people' : '$fresh new this month', onTap: onMembers),
          for (final person in x.top)
            CardRow(
              title: person.name,
              trailing: Text('${hoursText(person.hours)} h', style: text.titleMedium),
              onTap: () => open<void>(context, MemberScreen(person.id)),
            ),
          if (x.top.isEmpty) Text('Nobody has hours yet.', style: text.bodyMedium?.copyWith(color: tone.soft)),
          if (x.activity.isNotEmpty) ...[
            const Heading('Lately'),
            for (final (:step, :event) in x.activity)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text([step.what, event].nonNulls.join(': '), style: text.bodyMedium),
                    Text([step.who, momentText(step.at)].nonNulls.join(' · '), style: text.bodySmall),
                  ],
                ),
              ),
          ],
        ];
      },
    );
  }
}

/// The one coloured card. It leads to all numbers on the website.
class _Hero extends StatelessWidget {
  const _Hero({required this.hours, required this.people, required this.outings, required this.onTap});
  final double hours;
  final int people, outings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget small(int value, String label) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$value', style: text.titleLarge),
        Text(label, style: text.bodySmall?.copyWith(color: context.tone.text)),
      ],
    );
    return Semantics(
      container: true,
      button: true,
      hint: 'Opens all numbers on the website',
      child: Material(
        color: context.tone.hero,
        borderRadius: BorderRadius.circular(26),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(hoursText(hours), style: text.displaySmall?.copyWith(fontSize: 56, height: 1, letterSpacing: -2)),
                ),
                Text('hours of seva together', style: text.titleMedium),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 32,
                  runSpacing: 10,
                  children: [
                    small(people, people == 1 ? 'volunteer' : 'volunteers'),
                    small(outings, outings == 1 ? 'outing done' : 'outings done'),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  spacing: 6,
                  children: [
                    Flexible(child: Text('All numbers on the website', style: text.titleMedium)),
                    const Icon(Icons.open_in_new_rounded, size: 18),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Todo extends StatelessWidget {
  const _Todo(this.title, this.detail, this.onTap);
  final String title, detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CardRow(
    title: title,
    lines: [detail],
    leading: const CircleAvatar(
      radius: 19,
      backgroundColor: Brand.yellow,
      child: Icon(Icons.priority_high_rounded, color: Brand.ink, size: 21),
    ),
    onTap: onTap,
  );
}

/// How many of the people who are needed have signed up.
class _Filling extends StatelessWidget {
  const _Filling(this.share);
  final double share;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: LinearProgressIndicator(
        value: share.clamp(0, 1).toDouble(),
        minHeight: 7,
        color: Brand.green,
        backgroundColor: context.tone.line,
      ),
    ),
  );
}
