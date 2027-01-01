import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/outings.dart';
import '../links.dart';
import '../theme.dart';
import 'page.dart';

/// The day of an outing as on a page of a calendar.
class DateTile extends StatelessWidget {
  const DateTile(this.date, {super.key, this.bright = false});
  final DateTime date;
  final bool bright;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: 54,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: bright ? Brand.yellow : context.tone.page, borderRadius: BorderRadius.circular(13)),
      child: Column(
        children: [
          Text('${date.day}', style: text.titleLarge?.copyWith(height: 1.05, color: bright ? Brand.ink : null)),
          Text(monthText(date), style: text.bodySmall?.copyWith(height: 1.2, color: bright ? Brand.ink : null)),
        ],
      ),
    );
  }
}

/// When, where and who: the same for members and organisers.
class OutingFacts extends StatelessWidget {
  const OutingFacts(this.event, {super.key, this.more = const []});
  final Event event;
  final List<Fact> more;

  @override
  Widget build(BuildContext context) {
    final place = [event.place, event.address].nonNulls.toSet().join(', ');
    final phone = event.contactPhone;
    return Facts([
      Fact(Icons.event_rounded, weekdayText(event.date), event.time),
      if (place.isNotEmpty)
        Fact(
          Icons.place_outlined,
          event.place ?? place,
          event.address == event.place ? null : event.address,
          onTap: () => openMap(event.mapLink, place),
          hint: 'Opens the map',
        ),
      if (event.contactName != null || phone != null)
        Fact(
          Icons.call_outlined,
          event.contactName ?? 'Contact',
          phone,
          onTap: phone == null ? null : () => openPage(Uri(scheme: 'tel', path: phone)),
          hint: 'Calls',
        ),
      ...more,
    ]);
  }
}

class Fact {
  const Fact(this.icon, this.title, this.detail, {this.onTap, this.hint});
  final IconData icon;
  final String title;
  final String? detail, hint;
  final VoidCallback? onTap;
}

/// Lines with a small picture, in one card.
class Facts extends StatelessWidget {
  const Facts(this.facts, {super.key});
  final List<Fact> facts;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone, text = Theme.of(context).textTheme;
    return Material(
      color: tone.card,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, fact) in facts.indexed) ...[
            if (i > 0) Divider(height: 1, indent: 54, color: tone.line),
            MergeSemantics(
              child: Semantics(
                button: fact.onTap != null,
                hint: fact.hint,
                child: InkWell(
                  onTap: fact.onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      spacing: 14,
                      children: [
                        Icon(fact.icon, size: 24, color: tone.text),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(fact.title, style: text.titleMedium),
                              if (fact.detail != null) Text(fact.detail!, style: text.bodySmall),
                            ],
                          ),
                        ),
                        if (fact.onTap != null) Icon(Icons.chevron_right_rounded, color: tone.soft),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A heading with a longer text below it.
class TextBlock extends StatelessWidget {
  const TextBlock(this.title, this.body, {super.key});
  final String title, body;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Heading(title),
      SelectableText(body, style: Theme.of(context).textTheme.bodyLarge),
    ],
  );
}

/// What happened, the newest first.
class HistoryList extends StatelessWidget {
  const HistoryList(this.lines, {super.key});
  final List<LogLine> lines;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Heading('What happened'),
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: context.tone.soft, shape: BoxShape.circle),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(line.what, style: text.bodyMedium),
                      Text([line.who, momentText(line.at)].nonNulls.join(' · '), style: text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

Color? stateColor(MyState state) => switch (state) {
  MyState.signedUp || MyState.canCheckIn || MyState.canCheckOut || MyState.attended => Brand.mint,
  MyState.full || MyState.waiting => Brand.sand,
  MyState.cancelled || MyState.missed => Brand.peach,
  _ => null,
};
