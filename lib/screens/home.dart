import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/api.dart';
import '../data/honours.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/common.dart';
import '../widgets/medal.dart';
import '../widgets/outing_parts.dart';
import '../widgets/page.dart';
import 'badges.dart';
import 'outings.dart';
import 'scan.dart';
import 'shell.dart';
import 'tasks.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key, required this.state, required this.onRefresh, required this.onBadges, required this.onOutings});
  final DashboardState state;
  final Future<void> Function() onRefresh;
  final VoidCallback onBadges, onOutings;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, tone = context.tone;
    final dashboard = state.dashboard;
    return ValueListenableBuilder<Session?>(
      valueListenable: Services.of(context).api.sessions,
      builder: (context, session, _) => TabPage(
        onRefresh: onRefresh,
        children: [
          Semantics(header: true, child: Text('Hi ${session?.user.firstName ?? ''}!', style: text.headlineMedium)),
          const SizedBox(height: 18),
          if (session != null && !session.user.emailVerified) ...[const _ConfirmEmail(), const SizedBox(height: 14)],
          if (state.saved) ...[
            const Notice('You are offline. These are your numbers from the last time.', icon: Icons.cloud_off_rounded),
            const SizedBox(height: 14),
          ],
          if (state.problem != null) ...[
            Notice(state.problem!, isError: true, action: TextLink('Try again', onTap: onRefresh)),
            const SizedBox(height: 14),
          ],
          if (dashboard != null)
            ..._content(context, dashboard, text, tone)
          else if (state.problem == null) ...const [Blank(190), SizedBox(height: 28), Blank(130), SizedBox(height: 14), Blank(90)],
        ],
      ),
    );
  }

  List<Widget> _content(BuildContext context, Dashboard dashboard, TextTheme text, Tone tone) {
    final earned = [
      for (final h in allHonours(dashboard.impact))
        if (dashboard.impact.badges.containsKey(h.name)) h,
    ]..sort((a, b) => (dashboard.impact.badges[b.name] ?? DateTime(0)).compareTo(dashboard.impact.badges[a.name] ?? DateTime(0)));
    final next = nextHonour(dashboard.impact);
    final now = dashboard.upcoming;
    return [
      _HoursCard(dashboard.impact),
      if (now.any((x) => x.isNow(DateTime.now()))) ...[
        const SizedBox(height: 14),
        AppButton(
          'Scan the code',
          kind: ButtonKind.accent,
          icon: Icons.qr_code_scanner_rounded,
          onTap: () => open<void>(context, const ScanScreen()),
        ),
      ],
      Heading('Coming up', action: 'All outings', onTap: onOutings),
      if (dashboard.upcoming.isEmpty)
        const Nothing('You have not signed up for anything yet. Have a look at the outings!')
      else
        for (final x in dashboard.upcoming)
          CardRow(
            title: x.title,
            lines: [x.time, x.place],
            leading: DateTile(x.date, bright: true),
            onTap: () => open<void>(context, OutingScreen(x.id)),
          ),
      if (state.tasks.isNotEmpty) ...[
        Heading('To do', action: 'All tasks', onTap: () => open<void>(context, const MyTasksScreen())),
        for (final task in state.tasks.take(3)) TaskRow(task, onTap: () => open<void>(context, TaskScreen(task.id))),
      ],
      Heading('Badges', action: 'See all', onTap: onBadges),
      const SizedBox(height: 8),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          spacing: 12,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final honour in earned.take(6)) BadgeTile(honour, dashboard.impact, width: 108),
            if (next != null) BadgeTile(next, dashboard.impact, width: 108, besideRibbons: earned.isNotEmpty),
          ],
        ),
      ),
      const Heading('Where you helped'),
      if (dashboard.history.isEmpty)
        Text('Your first outing will be remembered here.', style: text.bodyMedium?.copyWith(color: tone.soft))
      else
        for (final x in dashboard.history)
          CardRow(
            title: x.title,
            lines: [weekdayText(x.date)],
            leading: DateTile(x.date),
            trailing: x.hours == null ? const SizedBox() : Text('${hoursText(x.hours!)} h', style: text.titleMedium),
            onTap: () => open<void>(context, OutingScreen(x.id)),
          ),
    ];
  }
}

/// The one coloured card: hours, rank and the way to the next rank.
class _HoursCard extends StatelessWidget {
  const _HoursCard(this.impact);
  final Impact impact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, tone = context.tone;
    final index = Rank.indexFor(impact.hours);
    final rank = ranks[index], next = index + 1 < ranks.length ? ranks[index + 1] : null;
    final progress = next == null ? 1.0 : ((impact.hours - rank.fromHours) / (next.fromHours - rank.fromHours)).clamp(0.0, 1.0);
    return Semantics(
      container: true,
      button: true,
      label: 'All ranks',
      child: Material(
        color: tone.hero,
        borderRadius: BorderRadius.circular(26),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => open(context, RanksScreen(hours: impact.hours)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 16, 20),
            child: Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: impact.hours),
                        duration: Duration(milliseconds: isCalm(context) ? 0 : 1100),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) => FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            hoursText(value == impact.hours ? value : value.floorToDouble()),
                            semanticsLabel: '${hoursText(impact.hours)} hours',
                            style: text.displaySmall?.copyWith(fontSize: 60, height: 1, letterSpacing: -2.5),
                          ),
                        ),
                      ),
                      ExcludeSemantics(child: Text(impact.hours == 1 ? 'hour of seva' : 'hours of seva', style: text.titleMedium)),
                      const SizedBox(height: 14),
                      Text(rank.name, style: text.titleLarge),
                      const SizedBox(height: 2),
                      Text(
                        next == null ? 'The highest rank there is.' : '${hoursText(next.fromHours - impact.hours)} more to ${next.name}',
                        style: text.bodySmall?.copyWith(color: tone.text),
                      ),
                    ],
                  ),
                ),
                RankRing(rank: rank, progress: progress),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConfirmEmail extends StatefulWidget {
  const _ConfirmEmail();

  @override
  State<_ConfirmEmail> createState() => _ConfirmEmailState();
}

class _ConfirmEmailState extends State<_ConfirmEmail> {
  String? _answer;
  bool _busy = false;

  Future<void> _send() async {
    setState(() => _busy = true);
    String answer;
    try {
      answer = await Services.of(context).api.resendVerification();
    } on ApiException catch (error) {
      answer = error.message;
    }
    if (mounted) {
      setState(() {
        _answer = answer;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Notice(
    _answer ?? 'Please confirm your email. The link is in your inbox, and you need it before your first outing.',
    icon: Icons.mark_email_unread_outlined,
    action: _answer == null ? TextLink(_busy ? 'Sending…' : 'Send the link again', onTap: _busy ? null : _send) : null,
  );
}

/// A friendly word where a list is empty.
class Nothing extends StatelessWidget {
  const Nothing(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(6, 16, 20, 14),
    decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(20)),
    child: Row(
      children: [
        const Buddy(color: Brand.green, width: 46, ratio: 1.3, look: Offset(.8, 0)),
        const SizedBox(width: 6),
        Expanded(child: Text(message, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    ),
  );
}
