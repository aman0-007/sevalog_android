import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/api.dart';
import '../data/rules.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/common.dart';

/// Asks for a link by email. The new password is chosen on the page behind that link.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.email = ''});
  final String email;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.email);
  String? _error, _problem, _sentTo;
  bool _busy = false;
  int _wait = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || _wait > 0) return;
    setState(() {
      _problem = null;
      _error = Rules.email(_email.text);
    });
    if (_error != null) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await Services.of(context).api.requestPasswordReset(_email.text);
      if (!mounted) return;
      setState(() {
        _sentTo = _email.text.trim();
        _wait = 60;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() => _wait--);
        if (_wait <= 0) timer.cancel();
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _problem = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, soft = context.tone.soft;
    final sentTo = _sentTo;
    return FormPage(
      header: const Align(alignment: Alignment.centerLeft, child: BackArrow()),
      footer: sentTo == null
          ? AppButton('Send me a link', busy: _busy, onTap: _send)
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppButton('Back to log in', onTap: () => Navigator.pop(context)),
                const SizedBox(height: 10),
                AppButton(
                  _wait > 0 ? 'Send again in $_wait s' : 'Send again',
                  kind: ButtonKind.quiet,
                  busy: _busy,
                  onTap: _wait > 0 ? null : _send,
                ),
              ],
            ),
      children: [
        const SizedBox(height: 12),
        Center(
          child: SizedBox(
            height: 156,
            child: Stack(
              alignment: Alignment.bottomCenter,
              clipBehavior: Clip.none,
              children: [
                Buddy(
                  color: Brand.blue,
                  width: 84,
                  ratio: 1.25,
                  arms: sentTo == null ? Arms.down : Arms.up,
                  look: Offset(0, sentTo == null ? 0 : -1),
                ),
                if (sentTo != null)
                  const Positioned(
                    top: -14,
                    child: SizedBox(width: 74, height: 50, child: CustomPaint(painter: _LetterPainter())),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(sentTo == null ? 'Forgot your password?' : 'Check your email', textAlign: TextAlign.center, style: text.headlineMedium),
        const SizedBox(height: 10),
        Semantics(
          liveRegion: true,
          child: Text(
            sentTo == null
                ? 'It happens. We will email you a link to choose a new one.'
                : 'If $sentTo has an account, the link is on its way. It can take a few minutes. Please look in the spam folder, too.',
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(color: soft),
          ),
        ),
        const SizedBox(height: 26),
        if (_problem != null) ...[Notice(_problem!, isError: true), const SizedBox(height: 18)],
        if (sentTo == null)
          AppField(
            label: 'Email',
            controller: _email,
            hint: 'name@example.com',
            error: _error,
            last: true,
            keyboard: TextInputType.emailAddress,
            autofill: const [AutofillHints.email],
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onDone: _send,
          )
        else
          Center(
            child: TextLink(
              'Use another email',
              onTap: () {
                _timer?.cancel();
                setState(() {
                  _sentTo = null;
                  _wait = 0;
                });
              },
            ),
          ),
      ],
    );
  }
}

class _LetterPainter extends CustomPainter {
  const _LetterPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)), Paint()..color = Brand.yellow);
    canvas.drawPath(
      Path()
        ..moveTo(w * .08, h * .14)
        ..lineTo(w / 2, h * .6)
        ..lineTo(w * .92, h * .14),
      Paint()
        ..color = Brand.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LetterPainter old) => false;
}
