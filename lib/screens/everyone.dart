import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/member_api.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/page.dart';
import 'home.dart';

/// Who gave the most hours: everywhere, at the same college, or in the same city.
class EveryoneScreen extends StatefulWidget {
  const EveryoneScreen({super.key});

  @override
  State<EveryoneScreen> createState() => _EveryoneScreenState();
}

class _EveryoneScreenState extends State<EveryoneScreen> {
  String _type = 'global';

  @override
  Widget build(BuildContext context) {
    final type = _type;
    return LoadPage(
      title: 'Who gives the most',
      question: type,
      load: () async {
        final api = Services.of(context).api;
        return (await api.leaderboard(type), type == 'global' ? await api.news() : const <({String text, DateTime at})>[]);
      },
      top: [
        Segments(
          options: const {'global': 'Everybody', 'college': 'My college', 'city': 'My city'},
          value: _type,
          onTap: (x) => setState(() => _type = x),
        ),
      ],
      builder: (context, answer) {
        final (rows, news) = answer;
        final text = Theme.of(context).textTheme, tone = context.tone;
        final given = rows.where((x) => x.hours > 0).toList();
        return [
          if (given.isEmpty)
            Nothing(
              rows.isEmpty && type != 'global'
                  ? 'Write your ${type == 'city' ? 'city' : 'college'} in your details to see others from there.'
                  : 'No hours yet. Yours could be the first.',
            ),
          for (final (i, row) in given.indexed)
            MergeSemantics(
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(color: row.isMe ? tone.hero : tone.card, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  spacing: 14,
                  children: [
                    Container(
                      constraints: const BoxConstraints(minWidth: 34),
                      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: i < 3 ? Brand.yellow : tone.page, borderRadius: BorderRadius.circular(10)),
                      child: Text('${i + 1}', style: text.titleMedium?.copyWith(color: i < 3 ? Brand.ink : null)),
                    ),
                    Expanded(
                      child: Text(
                        row.isMe ? '${row.name} (you)' : row.name,
                        style: text.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text('${hoursText(row.hours)} h', style: text.titleMedium),
                  ],
                ),
              ),
            ),
          if (news.isNotEmpty) ...[
            const Heading('Lately'),
            for (final x in news) CardRow(title: x.text, lines: [momentText(x.at)]),
          ],
        ];
      },
    );
  }
}
