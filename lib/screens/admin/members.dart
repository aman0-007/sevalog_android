import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/admin_api.dart';
import '../../data/models.dart';
import '../../data/people.dart';
import '../../data/rules.dart';
import '../../links.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/form.dart';
import '../../widgets/outing_parts.dart';
import '../../widgets/page.dart';
import '../home.dart';
import 'task_form.dart';

enum _Show {
  names('By name', 'name', 'active'),
  hours('Most hours', 'hours', 'active'),
  fresh('New', 'created', 'active'),
  inactive('Switched off', 'name', 'inactive');

  const _Show(this.label, this.sortBy, this.status);
  final String label, sortBy, status;
}

class MembersTab extends StatefulWidget {
  const MembersTab({super.key});

  @override
  State<MembersTab> createState() => _MembersTabState();
}

class _MembersTabState extends State<MembersTab> {
  static const _more = 50;
  String _search = '';
  _Show _show = _Show.names;
  int _limit = _more;

  @override
  Widget build(BuildContext context) {
    final search = _search, show = _show, limit = _limit;
    return LoadPage(
      isTab: true,
      title: 'People',
      question: (search, show, limit),
      load: () => Services.of(context).api.members(search: search, status: show.status, sortBy: show.sortBy, limit: limit),
      top: [
        SearchField(label: 'Name, email or number', onSearch: (x) => setState(() => _search = x)),
        Segments(options: {for (final x in _Show.values) x: x.label}, value: show, onTap: (x) => setState(() => _show = x)),
      ],
      builder: (context, rows) => [
        for (final x in rows.items)
          CardRow(
            title: x.name,
            lines: [show == _Show.fresh && x.since != null ? 'Since ${dayText(indianClock(x.since!))}' : x.city ?? x.phone],
            trailing: Text('${hoursText(x.hours)} h', style: Theme.of(context).textTheme.titleMedium),
            onTap: () => open<void>(context, MemberScreen(x.id)),
          ),
        if (rows.items.isEmpty) Nothing(search.isEmpty ? 'Nobody here.' : 'Nobody found for “$search”.'),
        if (rows.total > rows.items.length) ...[
          Text('${rows.items.length} of ${rows.total}', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 10),
          AppButton('Show more', kind: ButtonKind.quiet, onTap: () => setState(() => _limit += _more)),
        ],
      ],
    );
  }
}

class MemberScreen extends StatelessWidget {
  const MemberScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final api = Services.of(context).api;
    final isFullAdmin = api.sessions.value?.user.isFullAdmin ?? false;
    return LoadPage(
      load: () => api.member(id),
      builder: (context, x) {
        final birthday = DateTime.tryParse(x.text('date_of_birth') ?? '');
        final address = [x.text('residential_address'), x.city, x.text('state'), x.text('pincode')].nonNulls.join(', ');
        final emergency = [x.text('emergency_contact_name'), x.text('emergency_contact_relation')].nonNulls.join(', ');
        final emergencyPhone = x.text('emergency_contact_number');
        final details = [
          if (x.text('college_name') case final y?) Fact(Icons.school_outlined, y, x.text('education_level')),
          if (x.text('profession') case final y?) Fact(Icons.work_outline_rounded, y, null),
          if (birthday != null || x.text('gender') != null)
            Fact(Icons.cake_outlined, birthday == null ? x.text('gender')! : dayText(birthday), birthday == null ? null : x.text('gender')),
          if (x.text('blood_group') case final y?) Fact(Icons.bloodtype_outlined, 'Blood group $y', null),
          if (x.text('medical_conditions') case final y?) Fact(Icons.medical_information_outlined, 'Health', y),
          if (address.isNotEmpty) Fact(Icons.home_outlined, address, null),
          if (emergency.isNotEmpty || emergencyPhone != null)
            Fact(
              Icons.emergency_outlined,
              emergency.isEmpty ? 'In an emergency' : emergency,
              emergencyPhone,
              onTap: emergencyPhone == null ? null : () => openPage(Uri(scheme: 'tel', path: emergencyPhone)),
              hint: 'Calls',
            ),
          for (final (key, label, icon) in const [
            ('skills', 'Can', Icons.build_outlined),
            ('interested_activities', 'Likes', Icons.favorite_outline_rounded),
            ('languages_spoken', 'Speaks', Icons.translate_rounded),
          ])
            if (x.several(key).isNotEmpty) Fact(icon, label, x.several(key).join(', ')),
        ];
        return [
          PageTitle(x.name),
          Text(
            '${hoursText(x.hours)} hours, ${x.activities} ${x.activities == 1 ? 'activity' : 'activities'}'
            '${x.since == null ? '' : ', here since ${dayText(indianClock(x.since!))}'}',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.tone.soft),
          ),
          const SizedBox(height: 18),
          if (!x.isActive) ...[
            const Notice('This account is switched off. This person cannot log in.', icon: Icons.block_rounded),
            const SizedBox(height: 14),
          ],
          Facts([
            Fact(
              Icons.mail_outline_rounded,
              x.email,
              null,
              onTap: () => openPage(Uri(scheme: 'mailto', path: x.email)),
              hint: 'Writes an email',
            ),
            if (x.phone != null)
              Fact(
                Icons.call_outlined,
                x.phone!,
                null,
                onTap: () => openPage(Uri(scheme: 'tel', path: x.phone)),
                hint: 'Calls',
              ),
          ]),
          if (details.isNotEmpty) ...[const Heading('Details'), Facts(details)],
          if (x.isRestricted) ...[
            const SizedBox(height: 14),
            const Notice('Private details such as the address and health are only shown to full admins.', icon: Icons.lock_outline_rounded),
          ],
          const Heading('Outings'),
          for (final y in x.history)
            CardRow(
              title: y.title,
              lines: [y.status],
              leading: DateTile(y.date),
              trailing: y.hours > 0 ? Text('${hoursText(y.hours)} h', style: Theme.of(context).textTheme.titleMedium) : const SizedBox(),
            ),
          if (x.history.isEmpty) const Nothing('No outings yet.'),
          const SizedBox(height: 18),
          if (x.isActive)
            AppButton(
              'Give a task',
              kind: ButtonKind.quiet,
              icon: Icons.task_alt_rounded,
              onTap: () => open<void>(context, TaskForm(person: (id: x.id, name: x.name))),
            ),
          if (isFullAdmin) ...[
            const SizedBox(height: 10),
            AppButton(
              'Change name or contact',
              kind: ButtonKind.quiet,
              icon: Icons.edit_outlined,
              onTap: () => open<void>(context, _MemberForm(x)),
            ),
            const SizedBox(height: 10),
            if (x.isActive)
              ActButton(
                'Switch the account off',
                kind: ButtonKind.quiet,
                icon: Icons.person_off_outlined,
                question: 'Switch this account off?',
                explanation: '${x.name} is logged out and loses the places at coming outings. Hours and certificates stay.',
                work: () => api.deactivate(id),
                done: 'The account is switched off.',
              )
            else
              ActButton(
                'Switch the account on',
                kind: ButtonKind.quiet,
                icon: Icons.person_add_alt_rounded,
                work: () => api.reactivate(id),
                done: 'The account works again.',
              ),
          ],
        ];
      },
    );
  }
}

class _MemberForm extends StatefulWidget {
  const _MemberForm(this.member);
  final Member member;

  @override
  State<_MemberForm> createState() => _MemberFormState();
}

class _MemberFormState extends State<_MemberForm> with ServerForm {
  @override
  void initState() {
    super.initState();
    final x = widget.member;
    text('firstName', x.firstName);
    text('lastName', x.lastName);
    text('email', x.email);
    text('phoneNumber', x.phone ?? '');
  }

  Future<void> _save() async {
    final api = Services.of(context).api, navigator = Navigator.of(context), messenger = ScaffoldMessenger.of(context);
    final x = widget.member, phone = value('phoneNumber');
    final saved = await submit(
      {
        'firstName': Rules.name(value('firstName'), 'first name'),
        'lastName': Rules.name(value('lastName'), 'last name'),
        'email': Rules.email(value('email')),
        if (phone != (x.phone ?? '')) 'phoneNumber': Rules.optionalPhone(phone),
      },
      () => api.saveMember(x.id, {
        'firstName': value('firstName'),
        'lastName': value('lastName'),
        // Only when it was changed: a new address has to be confirmed again
        if (value('email') != x.email) 'email': value('email'),
        if (phone != (x.phone ?? '')) 'phoneNumber': phone.isEmpty ? null : Rules.compactPhone(phone),
      }),
    );
    if (saved) {
      say(messenger, 'Saved.');
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) => FormPage(
    scroll: scroll,
    header: const Align(alignment: Alignment.centerLeft, child: BackArrow()),
    footer: AppButton('Save', busy: busy, onTap: _save),
    children: [
      PageTitle(widget.member.name),
      const SizedBox(height: 20),
      ?problemNotice,
      field('firstName', 'First name', capitals: TextCapitalization.words, maxLength: 50),
      field('lastName', 'Last name', capitals: TextCapitalization.words, maxLength: 50),
      field(
        'email',
        'Email',
        keyboard: TextInputType.emailAddress,
        help: 'A new address has to be confirmed again. It is also the one to log in with.',
      ),
      field('phoneNumber', 'Mobile number', keyboard: TextInputType.phone, last: true, maxLength: 16),
    ],
  );
}
