import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/honours.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/common.dart';
import '../widgets/medal.dart';
import 'shell.dart';

/// The badge that is closest, among those the app can count itself.
Honour? nextHonour(Impact impact) {
  final open = [
    for (final h in honours)
      if (!impact.badges.containsKey(h.name) && h.progress(impact) != null) h,
  ];
  if (open.isEmpty) return null;
  return open.reduce((a, b) => b.progress(impact)! > a.progress(impact)! ? b : a);
}

class BadgesTab extends StatelessWidget {
  const BadgesTab({super.key, required this.state, required this.onRefresh});
  final DashboardState state;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, tone = context.tone;
    final impact = state.dashboard?.impact;
    if (impact == null) {
      return TabPage(
        onRefresh: onRefresh,
        children: [
          Text('Badges', style: text.headlineMedium),
          const SizedBox(height: 18),
          if (state.problem != null)
            Notice(state.problem!, isError: true, action: TextLink('Try again', onTap: onRefresh))
          else
            const Center(
              child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()),
            ),
        ],
      );
    }
    final all = allHonours(impact);
    final earned = all.where((h) => impact.badges.containsKey(h.name)).toList();
    final open = all.where((h) => !impact.badges.containsKey(h.name)).toList();
    return TabPage(
      onRefresh: onRefresh,
      children: [
        Semantics(header: true, child: Text('Badges', style: text.headlineMedium)),
        const SizedBox(height: 4),
        Text(
          earned.isEmpty ? 'Your first outing brings the first one.' : '${earned.length} of ${all.length} are yours.',
          style: text.bodyLarge?.copyWith(color: tone.soft),
        ),
        const SizedBox(height: 22),
        if (earned.isNotEmpty) ...[_Grid(earned, impact), const SizedBox(height: 30)],
        if (open.isNotEmpty) ...[
          Semantics(header: true, child: Text(earned.isEmpty ? 'To collect' : 'Still to collect', style: text.titleLarge)),
          const SizedBox(height: 14),
          _Grid(open, impact),
        ],
      ],
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid(this.items, this.impact);
  final List<Honour> items;
  final Impact impact;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Large letters need wider tiles
      final wanted = 100 * MediaQuery.textScalerOf(context).scale(1);
      final columns = (box.maxWidth / wanted).floor().clamp(2, 5);
      final width = (box.maxWidth - (columns - 1) * 10) / columns;
      return Wrap(
        spacing: 10,
        runSpacing: 18,
        children: [for (final honour in items) BadgeTile(honour, impact, width: width.floorToDouble())],
      );
    },
  );
}

/// A medal with its name. A tap shows the story behind it.
class BadgeTile extends StatelessWidget {
  const BadgeTile(this.honour, this.impact, {super.key, required this.width, this.besideRibbons = false});
  final Honour honour;
  final Impact impact;
  final double width;

  /// Keeps the names on one line when earned badges stand in the same row.
  final bool besideRibbons;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, tone = context.tone;
    final earned = impact.badges.containsKey(honour.name);
    return Semantics(
      button: true,
      label: '${honour.name}, ${earned ? 'earned' : 'not earned yet'}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          showBadge(context, honour, impact);
        },
        child: SizedBox(
          width: width,
          child: Column(
            spacing: 8,
            children: [
              Medal(
                honour,
                earned: earned,
                size: (width * .86).clamp(70, 104),
                progress: honour.progress(impact),
                ribbonRoom: earned || besideRibbons,
              ),
              Text(
                honour.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(height: 1.2, fontWeight: FontWeight.w600, color: earned ? tone.text : tone.soft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showBadge(BuildContext context, Honour honour, Impact impact) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: context.tone.page,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
  builder: (_) => _BadgeSheet(honour, impact),
);

class _BadgeSheet extends StatefulWidget {
  const _BadgeSheet(this.honour, this.impact);
  final Honour honour;
  final Impact impact;

  @override
  State<_BadgeSheet> createState() => _BadgeSheetState();
}

class _BadgeSheetState extends State<_BadgeSheet> with SingleTickerProviderStateMixin {
  late final _light = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
  Offset _tilt = Offset.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.impact.badges.containsKey(widget.honour.name) && !isCalm(context) && _light.isDismissed) _light.forward();
  }

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, tone = context.tone;
    final honour = widget.honour, impact = widget.impact;
    final earned = impact.badges.containsKey(honour.name);
    final day = impact.badges[honour.name]?.toLocal();
    final progress = honour.progress(impact);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 42,
            height: 5,
            decoration: BoxDecoration(color: tone.line, borderRadius: BorderRadius.circular(3)),
          ),
          const SizedBox(height: 24),
          // The medal follows the finger
          GestureDetector(
            onPanUpdate: (d) =>
                setState(() => _tilt = Offset((_tilt.dx + d.delta.dx / 90).clamp(-.7, .7), (_tilt.dy + d.delta.dy / 90).clamp(-.7, .7))),
            onPanEnd: (_) {
              setState(() => _tilt = Offset.zero);
              if (earned && !isCalm(context)) _light.forward(from: 0);
            },
            child: TweenAnimationBuilder<Offset>(
              tween: Tween(end: _tilt),
              duration: Duration(milliseconds: _tilt == Offset.zero ? 500 : 40),
              curve: _tilt == Offset.zero ? Curves.elasticOut : Curves.linear,
              builder: (context, tilt, child) => Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, .0015)
                  ..rotateY(tilt.dx)
                  ..rotateX(-tilt.dy),
                child: child,
              ),
              child: AnimatedBuilder(
                animation: _light,
                builder: (context, _) =>
                    Medal(honour, earned: earned, size: 190, progress: progress, shine: _light.value, ribbonRoom: earned),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(honour.name, textAlign: TextAlign.center, style: text.headlineMedium),
          const SizedBox(height: 8),
          Text(
            earned ? honour.reason : _asGoal(honour.reason),
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(color: tone.soft),
          ),
          if (earned ? day != null : honour.remaining(impact) != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(color: earned ? Brand.yellow : tone.card, borderRadius: BorderRadius.circular(12)),
              child: Text(
                earned ? 'Yours since ${dayText(day!)}' : honour.remaining(impact)!,
                style: text.titleMedium?.copyWith(color: earned ? Brand.ink : null),
              ),
            ),
          ],
          const SizedBox(height: 26),
          AppButton('Close', onTap: () => Navigator.pop(context)),
        ],
      ),
    );
  }

  /// "You gave 30 hours." becomes "Give 30 hours."
  static String _asGoal(String reason) => reason
      .replaceFirst(RegExp('^You finished'), 'Finish')
      .replaceFirst(RegExp('^You gave'), 'Give')
      .replaceFirst(' and completed', ' and complete')
      .replaceFirst(RegExp('^Took'), 'Take')
      .replaceFirst(RegExp('^Planned and ran'), 'Plan and run');
}

/// Every rank with the friend who wears it.
class RanksScreen extends StatelessWidget {
  const RanksScreen({super.key, required this.hours});
  final double hours;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, tone = context.tone;
    final current = Rank.indexFor(hours);
    return FormPage(
      header: const Align(alignment: Alignment.centerLeft, child: BackArrow()),
      children: [
        Semantics(header: true, child: Text('Ranks', style: text.headlineMedium)),
        const SizedBox(height: 4),
        Text('Your friend grows with your hours.', style: text.bodyLarge?.copyWith(color: tone.soft)),
        const SizedBox(height: 20),
        for (final (i, rank) in ranks.indexed)
          MergeSemantics(
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(8, 8, 18, 0),
              decoration: BoxDecoration(color: i == current ? tone.hero : tone.card, borderRadius: BorderRadius.circular(20)),
              clipBehavior: Clip.antiAlias,
              child: Row(
                children: [
                  SizedBox(
                    width: 92,
                    height: 92,
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        maxHeight: 140,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 9),
                          child: Opacity(
                            opacity: i <= current ? 1 : .32,
                            child: Buddy(color: rank.color, width: 46, ratio: 1.45, wear: rank.wear, tappable: i <= current),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(rank.name, style: text.titleMedium),
                          Text(i == 0 ? 'From the start' : 'From ${hoursText(rank.fromHours)} hours', style: text.bodySmall),
                        ],
                      ),
                    ),
                  ),
                  if (i == current)
                    Text('You', style: text.titleMedium)
                  else if (i < current)
                    Icon(Icons.check_rounded, color: tone.text, semanticLabel: 'Reached'),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
