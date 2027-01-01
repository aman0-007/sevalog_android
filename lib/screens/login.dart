import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/api.dart';
import '../data/rules.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/common.dart';
import 'forgot_password.dart';
import 'register.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.email = ''});
  final String email;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final _email = TextEditingController(text: widget.email);
  final _password = TextEditingController();
  final _passwordFocus = FocusNode(), _emailFocus = FocusNode();
  String? _emailError, _passwordError, _problem;
  bool _busy = false, _passwordShown = false;

  @override
  void initState() {
    super.initState();
    for (final focus in [_emailFocus, _passwordFocus]) {
      focus.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy) return;
    setState(() {
      _problem = null;
      _emailError = Rules.email(_email.text);
      _passwordError = _password.text.isEmpty ? 'Please enter your password.' : null;
    });
    if (_emailError != null) return _emailFocus.requestFocus();
    if (_passwordError != null) return _passwordFocus.requestFocus();
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      // The app shows the right screen as soon as there is a session
      await Services.of(context).api.signIn(_email.text, _password.text);
      TextInput.finishAutofillContext();
    } on ApiException catch (error) {
      if (mounted) setState(() => _problem = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final typed = (_email.text.length / 22).clamp(0.0, 1.0);
    return FormPage(
      header: const Align(alignment: Alignment.centerLeft, child: BackArrow()),
      footer: AppButton('Log in', busy: _busy, onTap: _login),
      children: [
        Center(
          // It reads along, and does not look at the password
          child: Buddy(
            color: Brand.yellow,
            width: 84,
            ratio: 1.3,
            mood: _problem != null ? Mood.oops : Mood.happy,
            arms: _passwordFocus.hasFocus && !_passwordShown ? Arms.hidingEyes : Arms.down,
            look: _emailFocus.hasFocus ? Offset(typed * 2 - 1, 1) : Offset.zero,
          ),
        ),
        const SizedBox(height: 14),
        Text('Good to see you again', textAlign: TextAlign.center, style: text.headlineMedium),
        const SizedBox(height: 24),
        if (_problem != null) ...[Notice(_problem!, isError: true), const SizedBox(height: 18)],
        AutofillGroup(
          child: Column(
            children: [
              AppField(
                label: 'Email',
                controller: _email,
                focusNode: _emailFocus,
                hint: 'name@example.com',
                error: _emailError,
                keyboard: TextInputType.emailAddress,
                autofill: const [AutofillHints.username, AutofillHints.email],
                onChanged: (_) => setState(() => _emailError = null),
                onDone: _passwordFocus.requestFocus,
              ),
              const SizedBox(height: 18),
              AppField(
                label: 'Password',
                controller: _password,
                focusNode: _passwordFocus,
                error: _passwordError,
                secret: true,
                last: true,
                autofill: const [AutofillHints.password],
                onSecretShown: (shown) => setState(() => _passwordShown = shown),
                onChanged: (_) {
                  if (_passwordError != null) setState(() => _passwordError = null);
                },
                onDone: _login,
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextLink('Forgot password?', onTap: () => open(context, ForgotPasswordScreen(email: _email.text))),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('New here?', style: text.bodyMedium),
            TextLink(
              'Join Humbloo',
              onTap: () => Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => const RegisterScreen())),
            ),
          ],
        ),
      ],
    );
  }
}
