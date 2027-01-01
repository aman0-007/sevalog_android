import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/api.dart';
import '../data/models.dart';
import '../data/rules.dart';
import '../links.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/common.dart';
import 'login.dart';

/// Registration in five short steps. Every step is checked before the next one opens.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

/// The fields in the order of the steps.
enum _F {
  firstName(0),
  lastName(0),
  email(0),
  phone(0),
  birthday(1),
  gender(1),
  bloodGroup(1),
  college(2),
  course(2),
  profession(2),
  address(2),
  city(2),
  state(2),
  pincode(2),
  emergencyName(3),
  emergencyRelation(3),
  emergencyPhone(3),
  medical(3),
  password(4),
  repeat(4);

  const _F(this.step);
  final int step;
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const _steps = [
    ('Hello! Who are you?', 'So that we know whom to expect.'),
    ('A bit more about you', 'Your blood group can help somebody in an emergency.'),
    ('Where do we find you?', 'Your college counts your hours, so please write its full name.'),
    ('Whom do we call?', 'Only used if something happens to you at an outing. You can add this later.'),
    ('Last step', 'What do you like, and how will you log in?'),
  ];

  static const _typed = [
    _F.firstName, _F.lastName, _F.email, _F.phone, _F.college, _F.course, _F.profession, _F.address, _F.city, _F.state, //
    _F.pincode, _F.emergencyName, _F.emergencyRelation, _F.emergencyPhone, _F.medical, _F.password, _F.repeat,
  ];

  /// How the server calls the fields, for its own error messages.
  static const _serverNames = {
    'firstName': _F.firstName, 'lastName': _F.lastName, 'email': _F.email, 'phoneNumber': _F.phone, //
    'dateOfBirth': _F.birthday, 'gender': _F.gender, 'bloodGroup': _F.bloodGroup, 'collegeName': _F.college,
    'educationLevel': _F.course, 'profession': _F.profession, 'residentialAddress': _F.address, 'city': _F.city,
    'state': _F.state, 'pincode': _F.pincode, 'emergencyContactName': _F.emergencyName,
    'emergencyContactRelation': _F.emergencyRelation, 'emergencyContactNumber': _F.emergencyPhone,
    'medicalConditions': _F.medical, 'password': _F.password,
  };

  final _text = {for (final f in _typed) f: TextEditingController()};
  final _focus = {for (final f in _typed) f: FocusNode()};
  final _errors = <_F, String>{};
  final _scroll = ScrollController();

  int _step = 0;
  bool _student = true, _busy = false, _passwordShown = false;
  DateTime? _birthday;
  String? _gender, _bloodGroup, _problem;
  bool _accountExists = false;
  final _languages = <String>{}, _skills = <String>{}, _interests = <String>{};

  String _value(_F f) => _text[f]!.text.trim();

  @override
  void initState() {
    super.initState();
    for (final f in [_F.password, _F.repeat]) {
      _focus[f]!.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final controller in _text.values) {
      controller.dispose();
    }
    for (final focus in _focus.values) {
      focus.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  String? _check(_F f) => switch (f) {
    _F.firstName => Rules.name(_value(f), 'first name'),
    _F.lastName => Rules.name(_value(f), 'last name'),
    _F.email => Rules.email(_value(f)),
    _F.phone => Rules.phone(_value(f)),
    _F.birthday => _birthday == null ? 'Please choose your date of birth.' : null,
    _F.gender => _gender == null ? 'Please choose one.' : null,
    _F.bloodGroup => _bloodGroup == null ? 'Please choose your blood group.' : null,
    _F.college => _student && _value(f).isEmpty ? 'Please enter the name of your college.' : null,
    _F.profession => !_student && _value(f).isEmpty ? 'Please enter what you do.' : null,
    _F.pincode => Rules.pincode(_value(f)),
    _F.emergencyPhone => Rules.optionalPhone(_value(f)),
    _F.password => Rules.newPassword(_text[f]!.text, utf8.encode(_text[f]!.text).length),
    _F.repeat => _text[f]!.text == _text[_F.password]!.text ? null : 'The two passwords are different.',
    _ => null,
  };

  bool _checkStep() {
    final fields = _F.values.where((f) => f.step == _step);
    setState(() {
      for (final f in fields) {
        final error = _check(f);
        error == null ? _errors.remove(f) : _errors[f] = error;
      }
    });
    final wrong = fields.where(_errors.containsKey).firstOrNull;
    if (wrong == null) return true;
    HapticFeedback.heavyImpact();
    _focus[wrong]?.requestFocus();
    return false;
  }

  void _show(int step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = step;
      _problem = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _next() {
    if (_busy || !_checkStep()) return;
    _step < _steps.length - 1 ? _show(_step + 1) : _register();
  }

  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _problem = null;
    });
    String? optional(_F f) => _value(f).isEmpty ? null : _value(f);
    final birthday = _birthday!;
    final Json profile = {
      'firstName': _value(_F.firstName),
      'lastName': _value(_F.lastName),
      'email': _value(_F.email),
      'password': _text[_F.password]!.text,
      'phoneNumber': Rules.compactPhone(_value(_F.phone)),
      'dateOfBirth': '${birthday.year}-${'${birthday.month}'.padLeft(2, '0')}-${'${birthday.day}'.padLeft(2, '0')}',
      'gender': _gender,
      'bloodGroup': _bloodGroup,
      _student ? 'collegeName' : 'profession': _value(_student ? _F.college : _F.profession),
      'educationLevel': ?(_student ? optional(_F.course) : null),
      'residentialAddress': ?optional(_F.address),
      'city': ?optional(_F.city),
      'state': ?optional(_F.state),
      'pincode': ?optional(_F.pincode),
      'emergencyContactName': ?optional(_F.emergencyName),
      'emergencyContactRelation': ?optional(_F.emergencyRelation),
      'emergencyContactNumber': ?(_value(_F.emergencyPhone).isEmpty ? null : Rules.compactPhone(_value(_F.emergencyPhone))),
      'medicalConditions': ?optional(_F.medical),
      'skills': [..._skills],
      'languagesSpoken': [..._languages],
      'interestedActivities': [..._interests],
    };
    try {
      await Services.of(context).api.register(profile);
      TextInput.finishAutofillContext();
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _accountExists = error.code == 'ACCOUNT_EXISTS';
        for (final MapEntry(:key, :value) in error.fields.entries) {
          if (_serverNames[key] case final field?) _errors[field] = value;
        }
      });
      // Back to the step with the field that the server did not like
      final wrong = _F.values.where(_errors.containsKey).firstOrNull;
      if (wrong != null) _show(wrong.step);
      setState(() => _problem = error.message);
      if (_scroll.hasClients) _scroll.jumpTo(0);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickBirthday() async {
    FocusScope.of(context).unfocus();
    final now = DateTime.now();
    final last = Rules.youngest(now);
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthday ?? DateTime(now.year - 19),
      firstDate: Rules.oldest(now),
      lastDate: last,
      initialDatePickerMode: _birthday == null ? DatePickerMode.year : DatePickerMode.day,
      helpText: 'Your date of birth',
      fieldLabelText: 'Date of birth',
    );
    if (picked != null && mounted) {
      setState(() {
        _birthday = picked;
        _errors.remove(_F.birthday);
      });
    }
  }

  Widget _field(
    _F f,
    String label, {
    String? hint,
    String? help,
    TextInputType? keyboard,
    TextCapitalization capitals = TextCapitalization.words,
    Iterable<String>? autofill,
    bool secret = false,
    int lines = 1,
    int maxLength = 100,
  }) {
    // "Next" on the keyboard goes to the next field that can be seen
    final order = _typed
        .where((x) => x.step == f.step && (x != _F.profession || !_student) && ((x != _F.college && x != _F.course) || _student))
        .toList();
    final index = order.indexOf(f), last = index == order.length - 1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: AppField(
        label: label,
        controller: _text[f]!,
        focusNode: _focus[f],
        hint: hint,
        help: help,
        error: _errors[f],
        keyboard: keyboard,
        capitals: secret ? TextCapitalization.none : capitals,
        autofill: autofill,
        secret: secret,
        lines: lines,
        maxLength: maxLength,
        last: last,
        onSecretShown: (shown) => setState(() => _passwordShown = shown),
        onChanged: (_) {
          if (_errors.containsKey(f) || secret) setState(() => _errors.remove(f));
        },
        onDone: last ? _next : () => _focus[order[index + 1]]!.requestFocus(),
      ),
    );
  }

  Widget _several(String label, List<String> options, Set<String> chosen) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Choices(
      label: label,
      options: options,
      chosen: chosen,
      several: true,
      onTap: (x) => setState(() => chosen.remove(x) || chosen.add(x)),
    ),
  );

  List<Widget> _fields() => switch (_step) {
    0 => [
      _field(_F.firstName, 'First name', autofill: const [AutofillHints.givenName], maxLength: 50),
      _field(_F.lastName, 'Last name', autofill: const [AutofillHints.familyName], maxLength: 50),
      _field(
        _F.email,
        'Email',
        hint: 'name@example.com',
        help: 'We send a link to confirm it.',
        keyboard: TextInputType.emailAddress,
        capitals: TextCapitalization.none,
        autofill: const [AutofillHints.email],
      ),
      _field(
        _F.phone,
        'Mobile number',
        hint: '98765 43210',
        keyboard: TextInputType.phone,
        autofill: const [AutofillHints.telephoneNumberNational],
        maxLength: 16,
      ),
    ],
    1 => [
      _BirthdayField(value: _birthday, error: _errors[_F.birthday], onTap: _pickBirthday),
      const SizedBox(height: 22),
      Choices(
        label: 'Gender',
        options: const ['Female', 'Male', 'Other'],
        chosen: {?_gender},
        error: _errors[_F.gender],
        onTap: (x) => setState(() {
          _gender = x;
          _errors.remove(_F.gender);
        }),
      ),
      const SizedBox(height: 22),
      Choices(
        label: 'Blood group',
        options: const ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'],
        chosen: {?_bloodGroup},
        error: _errors[_F.bloodGroup],
        onTap: (x) => setState(() {
          _bloodGroup = x;
          _errors.remove(_F.bloodGroup);
        }),
      ),
    ],
    2 => [
      Choices(
        label: 'I am',
        options: const ['A student', 'Working'],
        chosen: {_student ? 'A student' : 'Working'},
        onTap: (x) => setState(() => _student = x == 'A student'),
      ),
      const SizedBox(height: 22),
      if (_student) ...[
        _field(_F.college, 'College', hint: 'Full name of your college'),
        _field(_F.course, 'Course (optional)', hint: 'For example SY BCom', maxLength: 50),
      ] else
        _field(_F.profession, 'What do you do?', hint: 'For example nurse'),
      _field(_F.address, 'Address (optional)', autofill: const [AutofillHints.streetAddressLine1], maxLength: 250),
      _field(_F.city, 'City (optional)', hint: 'Mumbai', autofill: const [AutofillHints.addressCity], maxLength: 50),
      _field(_F.state, 'State (optional)', hint: 'Maharashtra', autofill: const [AutofillHints.addressState], maxLength: 50),
      _field(
        _F.pincode,
        'Pincode (optional)',
        hint: '400071',
        keyboard: TextInputType.number,
        autofill: const [AutofillHints.postalCode],
        maxLength: 6,
      ),
    ],
    3 => [
      _field(_F.emergencyName, 'Name'),
      _field(_F.emergencyRelation, 'Who is this to you?', hint: 'For example mother', maxLength: 50),
      _field(_F.emergencyPhone, 'Mobile number', hint: '98765 43210', keyboard: TextInputType.phone, maxLength: 16),
      _field(
        _F.medical,
        'Anything we should know about your health?',
        hint: 'Allergies, asthma, medicine…',
        lines: 3,
        maxLength: 500,
        capitals: TextCapitalization.sentences,
      ),
    ],
    _ => [
      _several('I like', const ['Environment', 'Education', 'Healthcare'], _interests),
      _several('I can', const ['Teaching', 'First Aid', 'Social Media', 'Event Mgmt'], _skills),
      _several('I speak', const ['English', 'Hindi', 'Marathi', 'Gujarati'], _languages),
      _field(_F.password, 'Choose a password', secret: true, autofill: const [AutofillHints.newPassword]),
      _Strength(Rules.passwordStrength(_text[_F.password]!.text)),
      _field(_F.repeat, 'Password again', secret: true, autofill: const [AutofillHints.newPassword]),
      TextLink('How we use your details', onTap: () => openPage(privacyPage)),
    ],
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, tone = context.tone;
    final (title, subtitle) = _steps[_step];
    final name = _value(_F.firstName);
    final hides = !_passwordShown && (_focus[_F.password]!.hasFocus || _focus[_F.repeat]!.hasFocus);
    return PopScope(
      canPop: _step == 0 && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy && _step > 0) _show(_step - 1);
      },
      child: FormPage(
        scroll: _scroll,
        header: Row(
          spacing: 14,
          children: [
            const BackArrow(),
            Expanded(
              child: Semantics(
                label: 'Step ${_step + 1} of ${_steps.length}',
                child: Row(
                  spacing: 5,
                  children: [
                    for (var i = 0; i < _steps.length; i++)
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          height: 7,
                          decoration: BoxDecoration(color: i <= _step ? tone.text : tone.line, borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ExcludeSemantics(
              child: Text('${_step + 1}/${_steps.length}', style: text.titleMedium?.copyWith(color: tone.soft)),
            ),
          ],
        ),
        footer: AppButton(
          _step == _steps.length - 1 ? 'Join Humbloo' : 'Next',
          kind: _step == _steps.length - 1 ? ButtonKind.accent : ButtonKind.main,
          busy: _busy,
          onTap: _next,
        ),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(_step == 1 && name.isNotEmpty ? 'Nice to meet you, $name' : title, style: text.headlineMedium),
                    ),
                    const SizedBox(height: 8),
                    Text(subtitle, style: text.bodyMedium?.copyWith(color: tone.soft)),
                  ],
                ),
              ),
              if (_step == 0 || _step == 4)
                Buddy(
                  color: _step == 0 ? Brand.red : Brand.green,
                  width: 50,
                  ratio: 1.35,
                  look: const Offset(-.5, .4),
                  arms: hides ? Arms.hidingEyes : (_step == 0 ? Arms.wave : Arms.down),
                ),
            ],
          ),
          const SizedBox(height: 24),
          if (_problem != null) ...[
            Notice(
              _problem!,
              isError: true,
              action: _accountExists
                  ? TextLink(
                      'Log in instead',
                      onTap: () =>
                          Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => LoginScreen(email: _value(_F.email)))),
                    )
                  : null,
            ),
            const SizedBox(height: 18),
          ],
          AutofillGroup(
            key: ValueKey(_step),
            onDisposeAction: AutofillContextAction.cancel,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: _fields()),
          ),
        ],
      ),
    );
  }
}

class _BirthdayField extends StatelessWidget {
  const _BirthdayField({required this.value, required this.error, required this.onTap});
  final DateTime? value;
  final String? error;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone, text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Date of birth', style: text.titleMedium),
        const SizedBox(height: 7),
        Material(
          color: tone.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: error == null ? BorderSide.none : BorderSide(color: tone.error, width: 1.6),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value == null ? 'Choose a day' : dayText(value!),
                      style: text.bodyLarge?.copyWith(color: value == null ? tone.soft : null),
                    ),
                  ),
                  Icon(Icons.calendar_today_rounded, size: 20, color: tone.soft),
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            error ?? 'You can join from 14 to 60 years.',
            style: text.bodySmall?.copyWith(color: error == null ? null : tone.error),
          ),
        ),
      ],
    );
  }
}

class _Strength extends StatelessWidget {
  const _Strength(this.level);
  final int level;

  @override
  Widget build(BuildContext context) {
    const words = ['At least 8 characters', 'Too short', 'Fine', 'Good', 'Strong'];
    const colors = [Brand.red, Brand.red, Brand.yellow, Brand.green, Brand.green];
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        spacing: 5,
        children: [
          for (var i = 1; i <= 4; i++)
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                height: 6,
                decoration: BoxDecoration(color: i <= level ? colors[level] : context.tone.line, borderRadius: BorderRadius.circular(3)),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 7),
            child: Semantics(liveRegion: true, child: Text(words[level], style: Theme.of(context).textTheme.bodySmall)),
          ),
        ],
      ),
    );
  }
}
