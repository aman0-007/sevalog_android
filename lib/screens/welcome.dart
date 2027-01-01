import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/common.dart';
import 'login.dart';
import 'register.dart';

/// Join or log in. The sentence changes, and always ends the same.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const _ideas = [
    ('someone new', 'clean a beach'),
    ('my best friend', 'teach a child'),
    ('my whole class', 'plant a tree'),
    ('my roommate', 'serve hot food'),
    ('four friends', 'paint a school'),
    ('a total stranger', 'feed street dogs'),
  ];
  int _idea = 0;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    if (!isCalm(context)) {
      _timer = Timer.periodic(const Duration(milliseconds: 3400), (_) {
        if (TickerMode.valuesOf(context).enabled) _next();
      });
    }
  }

  void _next() => setState(() => _idea = (_idea + 1) % _ideas.length);

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (who, what) = _ideas[_idea];
    final style = Theme.of(context).textTheme.displaySmall!;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight, maxWidth: 520),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 30,
                    children: [
                      const Wordmark(),
                      Semantics(
                        label: 'This Sunday, someone new and I will clean a beach because somebody should.',
                        child: ExcludeSemantics(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: _next,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 7,
                                children: [
                                  Text('This Sunday,', style: style),
                                  Row(
                                    children: [
                                      _Chip(who, Brand.yellow, style),
                                      Text(' and I', style: style),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      Text('will ', style: style),
                                      _Chip(what, Brand.red, style),
                                    ],
                                  ),
                                  Text('because', style: style),
                                  _Chip('somebody should.', Brand.mint, style),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Column(
                        children: [
                          const _Friends(),
                          AppButton('Join Humbloo', kind: ButtonKind.accent, onTap: () => open(context, const RegisterScreen())),
                          const SizedBox(height: 10),
                          AppButton('I have an account', kind: ButtonKind.quiet, onTap: () => open(context, const LoginScreen())),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text, this.color, this.style);
  final String text;
  final Color color;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final calm = isCalm(context);
    return AnimatedSize(
      duration: Duration(milliseconds: calm ? 1 : 300),
      curve: Curves.easeOutBack,
      alignment: Alignment.centerLeft,
      child: Container(
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(11)),
        padding: const EdgeInsets.fromLTRB(9, 2, 9, 5),
        child: AnimatedSwitcher(
          duration: Duration(milliseconds: calm ? 0 : 380),
          reverseDuration: Duration.zero,
          transitionBuilder: (child, animation) => SlideTransition(
            position: Tween(
              begin: const Offset(0, 1.1),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutBack)),
            child: child,
          ),
          child: Text(
            text,
            key: ValueKey(text),
            style: style.copyWith(color: Brand.ink),
          ),
        ),
      ),
    );
  }
}

/// The friends look over the edge of the button.
class _Friends extends StatelessWidget {
  const _Friends();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 74,
    child: ClipRect(
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            left: 4,
            top: -16,
            child: Buddy(color: Brand.red, width: 66, look: Offset(.7, 0)),
          ),
          Positioned(
            left: 86,
            top: 4,
            child: Buddy(color: Brand.blue, width: 54, look: Offset(-.4, -.5)),
          ),
          Positioned(
            right: 6,
            top: -10,
            child: Buddy(color: Brand.green, width: 62, look: Offset(-.8, 0)),
          ),
        ],
      ),
    ),
  );
}

/// The logo with the name.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 34});
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Humbloo',
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: size * .26,
        children: [
          CustomPaint(size: Size(size * 1.16, size * 1.12), painter: const LogoPainter()),
          Text(
            'humbloo',
            style: TextStyle(fontSize: size, height: 1, fontWeight: FontWeight.w700, letterSpacing: -size * .045, color: context.tone.text),
          ),
        ],
      ),
    ),
  );
}

/// Two friends, one smile. The same drawing as assets/home/logo.svg of the website.
class LogoPainter extends CustomPainter {
  const LogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 86;
    canvas
      ..scale(scale)
      ..translate(-8, -8);
    Path friend(double left, double right, double top) => Path()
      ..moveTo(left, 88)
      ..lineTo(left, top)
      ..arcToPoint(Offset(right, top), radius: Radius.circular((right - left) / 2))
      ..lineTo(right, 88)
      ..close();
    final ink = Paint()..color = Brand.ink;
    canvas
      ..drawPath(friend(12, 56, 34), Paint()..color = Brand.red)
      ..drawPath(friend(44, 90, 53), Paint()..color = Brand.yellow)
      ..drawCircle(const Offset(38, 42), 5.4, ink)
      ..drawCircle(const Offset(64, 50), 5.4, ink)
      ..drawPath(
        Path()
          ..moveTo(30, 60)
          ..quadraticBezierTo(50, 84, 76, 65),
        ink
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 5.6,
      );
  }

  @override
  bool shouldRepaint(LogoPainter old) => false;
}
