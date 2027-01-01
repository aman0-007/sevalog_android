import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/api.dart';
import '../data/member_api.dart';
import '../data/models.dart';
import '../data/outings.dart';
import '../data/sound.dart';
import '../widgets/common.dart';
import '../widgets/outing_parts.dart';
import '../widgets/page.dart';
import 'hello.dart';
import 'home.dart';
import 'scan.dart';

enum _Part { next, mine, past }

class OutingsTab extends StatefulWidget {
  const OutingsTab({super.key});

  @override
  State<OutingsTab> createState() => _OutingsTabState();
}

class _OutingsTabState extends State<OutingsTab> {
  _Part _part = _Part.next;

  @override
  Widget build(BuildContext context) => LoadPage(
    isTab: true,
    title: 'Outings',
    load: Services.of(context).api.outings,
    top: [
      Segments(
        options: const {_Part.next: 'Coming up', _Part.mine: 'Mine', _Part.past: 'Over'},
        value: _part,
        onTap: (x) => setState(() => _part = x),
      ),
    ],
    builder: (context, events) {
      final now = DateTime.now();
      // Somebody who still has to check out finds the outing under "Mine"
      bool past(Event x) => x.isOver(now) && x.myState(now) != MyState.canCheckOut;
      final shown = switch (_part) {
        _Part.next => events.where((x) => !past(x)).toList(),
        _Part.mine => events.where((x) => !past(x) && x.isMine).toList(),
        _Part.past => events.where(past).toList(),
      }..sort((a, b) => _part == _Part.past ? b.startsAt.compareTo(a.startsAt) : a.startsAt.compareTo(b.startsAt));
      return [
        for (final event in shown)
          CardRow(
            title: event.title,
            lines: [event.time, event.place],
            leading: DateTile(event.date, bright: _part != _Part.past),
            below: Tag(event.myState(now).label, color: stateColor(event.myState(now))),
            onTap: () => open<void>(context, OutingScreen(event.id)),
          ),
        if (shown.isEmpty)
          Nothing(switch (_part) {
            _Part.next => 'Nothing planned yet. The next outing will show up here.',
            _Part.mine => 'You have not signed up for anything yet.',
            _Part.past => 'Outings that are over will show up here.',
          }),
      ];
    },
  );
}

class OutingScreen extends StatelessWidget {
  const OutingScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final api = Services.of(context).api;
    return LoadPage(
      load: () async {
        final all = await api.outings();
        return all.firstWhere((x) => x.id == id, orElse: () => throw const ApiException('This outing is not there any more.'));
      },
      builder: (context, event) {
        final state = event.myState(DateTime.now()), text = Theme.of(context).textTheme;
        final deadline = event.deadline;
        final canJoin = state == MyState.open || state == MyState.full;
        return [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Tag(state.label, color: stateColor(state)),
              if (event.category != 'Other') Tag(event.category),
            ],
          ),
          const SizedBox(height: 12),
          PageTitle(event.title),
          const SizedBox(height: 18),
          if (state == MyState.signedUp) ...[
            const Notice('Checking in opens 30 minutes before the start. The organiser’s phone shows you the code.'),
            const SizedBox(height: 14),
          ],
          if (state == MyState.waiting) ...[
            const Notice('Every place is taken. When somebody cancels, the next person moves up. Please look here again before the day.'),
            const SizedBox(height: 14),
          ],
          OutingFacts(
            event,
            more: [
              Fact(
                Icons.group_outlined,
                event.maximum == null ? '${event.signedUp} signed up' : '${event.signedUp} of ${event.maximum} places taken',
                null,
              ),
              if (canJoin && deadline != null) Fact(Icons.timer_outlined, 'Sign up until', momentText(deadline)),
            ],
          ),
          if (event.myStatus == 'present') ...[
            const Heading('Your time'),
            Text(
              [
                if (event.checkedInAt case final at?) 'Checked in ${momentText(at)}',
                if (event.checkedOutAt case final at?) 'Checked out ${momentText(at)}',
                if (event.myHours > 0) '${hoursText(event.myHours)} hours counted',
              ].join('\n'),
              style: text.bodyLarge,
            ),
          ],
          if (event.description != null) TextBlock('What we do', event.description!),
        ];
      },
      footer: (context, event) {
        final state = event.myState(DateTime.now());
        final main = switch (state) {
          MyState.open => ActButton('I’m in', kind: ButtonKind.accent, work: () => api.signUp(id), done: 'You are in. See you there!'),
          MyState.full => ActButton('Join the waitlist', work: () => api.signUp(id), done: 'You are on the waitlist.'),
          MyState.canCheckIn || MyState.canCheckOut => AppButton(
            state == MyState.canCheckIn ? 'Scan to check in' : 'Scan to check out',
            kind: ButtonKind.accent,
            icon: Icons.qr_code_scanner_rounded,
            onTap: () => open<void>(context, const ScanScreen()),
          ),
          _ => null,
        };
        final canSayHi = hasSound && (state == MyState.canCheckIn || state == MyState.canCheckOut);
        if (main == null && !event.canWithdraw) return null;
        return Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            ?main,
            if (canSayHi)
              AppButton(
                state == MyState.canCheckIn ? 'Say hi to check in' : 'Say hi to check out',
                kind: ButtonKind.quiet,
                icon: Icons.waving_hand_outlined,
                onTap: () => open<void>(context, HelloScreen(event)),
              ),
            if (event.canWithdraw)
              ActButton(
                state == MyState.waiting ? 'Leave the waitlist' : 'I can’t come',
                kind: ButtonKind.quiet,
                question: state == MyState.waiting ? 'Leave the waitlist?' : 'Give up your place?',
                explanation: 'The next person on the waitlist gets it.',
                work: () => api.withdraw(id),
                done: 'Thank you for telling us.',
              ),
          ],
        );
      },
    );
  }
}
