import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/member_api.dart';
import '../data/models.dart';
import '../data/people.dart';
import '../data/rules.dart';
import '../widgets/common.dart';
import '../widgets/form.dart';
import '../widgets/page.dart';
import 'register.dart';

/// Loads the details of a member and opens the form with them.
class MyDetailsScreen extends StatefulWidget {
  const MyDetailsScreen({super.key});

  @override
  State<MyDetailsScreen> createState() => _MyDetailsScreenState();
}

class _MyDetailsScreenState extends State<MyDetailsScreen> {
  late final Future<Profile> Function() _load = Services.of(context).api.profile;
  Profile? _profile;

  @override
  Widget build(BuildContext context) {
    if (_profile case final profile?) return _DetailsForm(profile);
    return LoadPage(
      title: 'My details',
      load: _load,
      builder: (context, profile) {
        // The form keeps what was typed, so it is not built from the list that loads itself again
        WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? setState(() => _profile = profile) : null);
        return const [];
      },
    );
  }
}

class _DetailsForm extends StatefulWidget {
  const _DetailsForm(this.profile);
  final Profile profile;

  @override
  State<_DetailsForm> createState() => _DetailsFormState();
}

class _DetailsFormState extends State<_DetailsForm> with ServerForm {
  /// The fields that are typed, with the names of the answer and of the question.
  static const _typed = {
    'firstName': 'first_name',
    'lastName': 'last_name',
    'collegeName': 'college_name',
    'educationLevel': 'education_level',
    'profession': 'profession',
    'residentialAddress': 'residential_address',
    'city': 'city',
    'state': 'state',
    'pincode': 'pincode',
    'emergencyContactName': 'emergency_contact_name',
    'emergencyContactRelation': 'emergency_contact_relation',
    'emergencyContactNumber': 'emergency_contact_number',
    'medicalConditions': 'medical_conditions',
  };

  late DateTime? _birthday = widget.profile.birthday;
  late String _gender = widget.profile.get('gender'), _blood = widget.profile.get('blood_group');
  late final _skills = widget.profile.several('skills');
  late final _languages = widget.profile.several('languages_spoken');
  late final _interests = widget.profile.several('interested_activities');

  @override
  void initState() {
    super.initState();
    for (final MapEntry(:key, :value) in _typed.entries) {
      text(key, widget.profile.get(value));
    }
  }

  Future<void> _save() async {
    final api = Services.of(context).api, navigator = Navigator.of(context), messenger = ScaffoldMessenger.of(context);
    final phone = value('emergencyContactNumber');
    final saved = await submit(
      {
        'firstName': Rules.name(value('firstName'), 'first name'),
        'lastName': Rules.name(value('lastName'), 'last name'),
        'collegeName': value('collegeName').isEmpty && value('profession').isEmpty ? 'Please enter your college or what you do.' : null,
        // Numbers and pincodes that were saved earlier may look different
        if (phone != widget.profile.get('emergency_contact_number')) 'emergencyContactNumber': Rules.optionalPhone(phone),
        if (value('pincode') != widget.profile.get('pincode')) 'pincode': Rules.pincode(value('pincode')),
      },
      () => api.saveProfile({
        for (final key in _typed.keys) key: value(key),
        if (phone.isNotEmpty) 'emergencyContactNumber': Rules.compactPhone(phone),
        if (_birthday != null) 'dateOfBirth': isoDay(_birthday!),
        if (_gender.isNotEmpty) 'gender': _gender,
        if (_blood.isNotEmpty) 'bloodGroup': _blood,
        'skills': [..._skills],
        'languagesSpoken': [..._languages],
        'interestedActivities': [..._interests],
      }),
    );
    if (saved) {
      say(messenger, 'Your details are saved.');
      navigator.pop();
    }
  }

  Widget _several(String label, List<String> words, Set<String> chosen) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Choices(
      label: label,
      // Words from elsewhere stay, too
      options: {...words, ...chosen}.toList(),
      chosen: chosen,
      several: true,
      onTap: (x) => setState(() => chosen.remove(x) || chosen.add(x)),
    ),
  );

  Widget _one(String label, List<String> words, String chosen, ValueChanged<String> onTap) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Choices(
      label: label,
      options: {...words, if (chosen.isNotEmpty) chosen}.toList(),
      chosen: {chosen},
      onTap: (x) => setState(() => onTap(x)),
    ),
  );

  @override
  Widget build(BuildContext context) => FormPage(
    scroll: scroll,
    header: const Align(alignment: Alignment.centerLeft, child: BackArrow()),
    footer: AppButton('Save', busy: busy, onTap: _save),
    children: [
      const PageTitle('My details'),
      const SizedBox(height: 20),
      ?problemNotice,
      field('firstName', 'First name', capitals: TextCapitalization.words, maxLength: 50),
      field('lastName', 'Last name', capitals: TextCapitalization.words, maxLength: 50),
      Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: PickerField(
          label: 'Date of birth',
          value: _birthday == null ? null : dayText(_birthday!),
          hint: 'Choose a day',
          error: errors['dateOfBirth'],
          onTap: () async {
            FocusScope.of(context).unfocus();
            final picked = await pickBirthday(context, _birthday);
            if (picked != null && mounted) setState(() => _birthday = picked);
          },
        ),
      ),
      _one('Gender', genderWords, _gender, (x) => _gender = x),
      _one('Blood group', bloodGroups, _blood, (x) => _blood = x),
      const Heading('College or work', first: true),
      field('collegeName', 'College', capitals: TextCapitalization.words, maxLength: 100),
      field('educationLevel', 'Course', maxLength: 50),
      field('profession', 'What do you do?', maxLength: 100),
      const Heading('Where you live', first: true),
      field('residentialAddress', 'Address', maxLength: 250),
      field('city', 'City', capitals: TextCapitalization.words, maxLength: 50),
      field('state', 'State', capitals: TextCapitalization.words, maxLength: 50),
      field('pincode', 'Pincode', keyboard: TextInputType.number, maxLength: 10),
      const Heading('If something happens', first: true),
      field('emergencyContactName', 'Whom do we call?', capitals: TextCapitalization.words, maxLength: 100),
      field('emergencyContactRelation', 'Who is this to you?', maxLength: 50),
      field('emergencyContactNumber', 'Their mobile number', keyboard: TextInputType.phone, maxLength: 16),
      field('medicalConditions', 'Anything we should know about your health?', lines: 3, maxLength: 500),
      const Heading('What you like', first: true),
      _several('I like', interestWords, _interests),
      _several('I can', skillWords, _skills),
      _several('I speak', languageWords, _languages),
      Notice('Your email (${widget.profile.get('email')}) and your mobile number can only be changed by an organiser.'),
    ],
  );
}
