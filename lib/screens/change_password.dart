import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/member_api.dart';
import '../data/rules.dart';
import '../widgets/common.dart';
import '../widgets/form.dart';
import '../widgets/page.dart';
import 'register.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> with ServerForm {
  @override
  void initState() {
    super.initState();
    text('newPassword').addListener(() => setState(() {}));
  }

  Future<void> _save() async {
    // Spaces at the ends are part of a password
    final current = text('currentPassword').text, next = text('newPassword').text;
    final api = Services.of(context).api, navigator = Navigator.of(context), messenger = ScaffoldMessenger.of(context);
    final saved = await submit({
      'currentPassword': current.isEmpty ? 'Please enter your password.' : null,
      'newPassword': Rules.newPassword(next, utf8.encode(next).length),
      'repeat': next == text('repeat').text ? null : 'The two passwords are different.',
    }, () => api.changePassword(current, next));
    if (saved) {
      TextInput.finishAutofillContext();
      say(messenger, 'Your password is changed.');
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) => FormPage(
    scroll: scroll,
    header: const Align(alignment: Alignment.centerLeft, child: BackArrow()),
    footer: AppButton('Change password', busy: busy, onTap: _save),
    children: [
      const PageTitle('New password'),
      const SizedBox(height: 20),
      ?problemNotice,
      AutofillGroup(
        child: Column(
          children: [
            field('currentPassword', 'Your password now', secret: true, maxLength: 100, autofill: const [AutofillHints.password]),
            field('newPassword', 'New password', secret: true, maxLength: 100, autofill: const [AutofillHints.newPassword]),
            PasswordStrength(Rules.passwordStrength(text('newPassword').text)),
            field('repeat', 'New password again', secret: true, last: true, maxLength: 100, autofill: const [AutofillHints.newPassword]),
          ],
        ),
      ),
      const Notice('Every other phone and computer where you are logged in will be logged out.'),
    ],
  );
}
