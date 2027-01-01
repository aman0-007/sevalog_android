import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/honours.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/common.dart';
import '../widgets/medal.dart';

/// Three small things to play with. Each one says what seva feels like.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _pages = PageController();
  int _page = 0;
  static const _count = 3;

  void _finish() => Services.of(context).settings.finishIntro();

  void _next() {
    if (_page == _count - 1) return _finish();
    isCalm(context)
        ? _pages.jumpToPage(_page + 1)
        : _pages.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tone = context.tone;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 12, 0),
                child: Visibility(
                  visible: _page < _count - 1,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: TextLink('Skip', onTap: _finish),
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (page) => setState(() => _page = page),
                children: const [_CleanPage(), _FriendsPage(), _MedalPage()],
              ),
            ),
            Semantics(
              label: 'Page ${_page + 1} of $_count',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 7,
                children: [
                  for (var i = 0; i < _count; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: i == _page ? 26 : 8,
                      height: 8,
                      decoration: BoxDecoration(color: i == _page ? tone.text : tone.line, borderRadius: BorderRadius.circular(4)),
                    ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
                child: AppButton(_page == _count - 1 ? 'Let’s go' : 'Next', onTap: _next),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Picture above, words below. On low screens the picture gets smaller and the text scrolls.
class _IntroPage extends StatelessWidget {
  const _IntroPage({required this.picture, required this.title, required this.text, required this.tip, required this.ground});

  final Widget picture;
  final String title, text, tip;
  final Color ground;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, box) {
        final height = (box.maxHeight * .56 / MediaQuery.textScalerOf(context).scale(1)).clamp(160.0, 380.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  // Not much wider than high, or the heads of the friends would be cut off
                  width: min(box.maxWidth - 48, height * 1.25),
                  height: height,
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(150), bottom: Radius.circular(28)),
                    child: ColoredBox(
                      color: ground,
                      child: FittedBox(
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, .5),
                        child: SizedBox(width: 360, height: 380, child: picture),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Semantics(
                    key: ValueKey(tip),
                    liveRegion: true,
                    child: Text(
                      tip,
                      textAlign: TextAlign.center,
                      style: styles.titleMedium?.copyWith(color: context.tone.soft),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(title, textAlign: TextAlign.center, style: styles.headlineMedium),
                const SizedBox(height: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    style: styles.bodyLarge?.copyWith(color: context.tone.soft),
                  ),
                ),
                const SizedBox(height: 18),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CleanPage extends StatefulWidget {
  const _CleanPage();

  @override
  State<_CleanPage> createState() => _CleanPageState();
}

class _CleanPageState extends State<_CleanPage> with AutomaticKeepAliveClientMixin {
  final _gone = <int>{};
  Offset _look = const Offset(.6, .8);

  @override
  bool get wantKeepAlive => true;

  static const _litter = [(54.0, 300.0, Litter.bottle), (262.0, 316.0, Litter.cup), (292.0, 262.0, Litter.bag), (150.0, 322.0, Litter.bag)];

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final clean = _gone.length == _litter.length;
    return _IntroPage(
      ground: Brand.sky,
      title: 'Because somebody should',
      text: 'A dirty beach, a child who wants to read, a hungry neighbour. You see it, and you go.',
      tip: clean
          ? 'Clean! That felt good, right?'
          : _gone.isEmpty
          ? 'Tap the litter to pick it up'
          : '${_litter.length - _gone.length} to go',
      picture: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _BeachPainter())),
          Positioned(
            left: 98,
            bottom: 106,
            child: Buddy(
              color: Brand.red,
              width: 92,
              look: clean ? Offset.zero : _look,
              arms: clean ? Arms.up : Arms.down,
              mood: clean ? Mood.joy : Mood.happy,
              lineColor: Brand.ink,
            ),
          ),
          for (final (i, (x, y, kind)) in _litter.indexed)
            Positioned(
              left: x - 28,
              top: y - 28,
              child: Semantics(
                button: true,
                label: _gone.contains(i) ? null : 'Pick up the ${kind.name}',
                hidden: _gone.contains(i),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _gone.contains(i)
                      ? null
                      : () {
                          HapticFeedback.mediumImpact();
                          setState(() {
                            _gone.add(i);
                            _look = Offset(((x - 185) / 120).clamp(-1, 1), .8);
                          });
                        },
                  child: AnimatedScale(
                    scale: _gone.contains(i) ? 0 : 1,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeInBack,
                    child: SizedBox.square(dimension: 56, child: CustomPaint(painter: LitterPainter(kind))),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FriendsPage extends StatefulWidget {
  const _FriendsPage();

  @override
  State<_FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<_FriendsPage> with AutomaticKeepAliveClientMixin {
  int _friends = 1;

  @override
  bool get wantKeepAlive => true;

  static const _people = [
    (126.0, 74.0, 1.55, Brand.yellow),
    (232.0, 62.0, 1.45, Brand.blue),
    (26.0, 60.0, 1.6, Brand.green),
    (190.0, 46.0, 1.35, Brand.red),
    (86.0, 44.0, 1.4, Colors.white),
  ];

  static const _tips = [
    'Tap to bring a friend',
    'Two of you. Already better.',
    'Three. Now it is a team.',
    'Four. Somebody started singing.',
    'Five friends, and no one is a stranger.',
  ];

  void _bring() {
    HapticFeedback.mediumImpact();
    setState(() => _friends = _friends == _people.length ? 1 : _friends + 1);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final all = _friends == _people.length;
    return _IntroPage(
      ground: Brand.pink,
      title: 'Come alone. Go home with a gang.',
      text: 'Meet people from other courses and colleges while you work side by side.',
      tip: _tips[_friends - 1],
      picture: Semantics(
        button: true,
        label: 'Bring a friend',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _bring,
          child: Stack(
            children: [
              const Positioned(left: 0, right: 0, bottom: 0, height: 92, child: ColoredBox(color: Brand.red)),
              for (final (i, (x, width, ratio, color)) in _people.indexed)
                Positioned(
                  left: x - width * .28,
                  bottom: i < 3 ? 78 : 30,
                  child: AnimatedSlide(
                    offset: i < _friends ? Offset.zero : const Offset(0, -2.4),
                    duration: Duration(milliseconds: isCalm(context) ? 0 : 480),
                    curve: Curves.easeOutBack,
                    child: AnimatedOpacity(
                      opacity: i < _friends ? 1 : 0,
                      duration: const Duration(milliseconds: 160),
                      child: Buddy(
                        color: color == Brand.red ? Brand.orange : color,
                        width: width,
                        ratio: ratio,
                        tappable: false,
                        lineColor: Brand.ink,
                        look: Offset(x > 150 ? -.7 : .7, 0),
                        arms: all ? Arms.up : (i == 0 && _friends == 1 ? Arms.wave : Arms.down),
                        mood: all ? Mood.joy : Mood.happy,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MedalPage extends StatefulWidget {
  const _MedalPage();

  @override
  State<_MedalPage> createState() => _MedalPageState();
}

class _MedalPageState extends State<_MedalPage> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
  static const _shown = [0, 6, 13, 15, 16];
  int _medal = 0;

  void _flip() {
    HapticFeedback.mediumImpact();
    setState(() => _medal = (_medal + 1) % _shown.length);
    if (!isCalm(context)) _turn.forward(from: 0);
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final honour = honours[_shown[_medal]];
    return _IntroPage(
      ground: Brand.mint,
      title: 'Every hour is remembered',
      text: 'Your hours, badges and certificates stay in one place, ready when your college asks.',
      tip: _medal == 0 && !_turn.isAnimating ? 'Tap the medal' : honour.name,
      picture: Semantics(
        button: true,
        label: 'Show another badge',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _flip,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: 52,
                child: AnimatedBuilder(
                  animation: _turn,
                  builder: (context, child) => Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, .0015)
                      ..rotateY((1 - Curves.easeOut.transform(_turn.isAnimating ? _turn.value : 1)) * pi),
                    child: Medal(honour, earned: true, size: 176, shine: _turn.isAnimating ? _turn.value : 0),
                  ),
                ),
              ),
              Positioned(
                bottom: -26,
                left: 40,
                child: Buddy(
                  color: Brand.blue,
                  width: 74,
                  arms: Arms.up,
                  mood: Mood.joy,
                  look: const Offset(.5, -1),
                  tappable: false,
                  lineColor: Brand.ink,
                ),
              ),
              const Positioned(
                bottom: -40,
                right: 34,
                child: Buddy(color: Brand.yellow, width: 78, look: Offset(-.5, -1), tappable: false, lineColor: Brand.ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum Litter { bottle, cup, bag }

class LitterPainter extends CustomPainter {
  const LitterPainter(this.kind);
  final Litter kind;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    switch (kind) {
      case Litter.bottle:
        canvas
          ..rotate(1.2)
          ..drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-8, -10, 16, 30), const Radius.circular(4)), Paint()..color = Brand.blue)
          ..drawRect(const Rect.fromLTWH(-4, -20, 8, 12), Paint()..color = Brand.blue)
          ..drawRect(const Rect.fromLTWH(-5, -23, 10, 5), Paint()..color = Colors.white);
      case Litter.cup:
        canvas
          ..rotate(-.4)
          ..drawPath(
            Path()..addPolygon(const [Offset(-13, -15), Offset(13, -15), Offset(9, 16), Offset(-9, 16)], true),
            Paint()..color = Brand.red,
          )
          ..drawRRect(
            RRect.fromRectAndRadius(const Rect.fromLTWH(-15, -18, 30, 6), const Radius.circular(3)),
            Paint()..color = Colors.white,
          );
      case Litter.bag:
        canvas.drawPath(
          Path()
            ..moveTo(-20, 15)
            ..quadraticBezierTo(-24, -4, -8, -6)
            ..lineTo(-12, -16)
            ..lineTo(0, -9)
            ..lineTo(11, -17)
            ..lineTo(8, -6)
            ..quadraticBezierTo(24, -3, 20, 15)
            ..close(),
          Paint()..color = Colors.white,
        );
    }
  }

  @override
  bool shouldRepaint(LitterPainter old) => old.kind != kind;
}

class _BeachPainter extends CustomPainter {
  const _BeachPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas
      ..drawCircle(Offset(w * .76, h * .24), 30, Paint()..color = Brand.yellow)
      ..drawRect(Rect.fromLTRB(0, h * .5, w, h), Paint()..color = Brand.blue);
    final sand = Path()
      ..moveTo(0, h * .64)
      ..quadraticBezierTo(w * .5, h * .57, w, h * .63)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(sand, Paint()..color = const Color(0xFFFFE08A));
  }

  @override
  bool shouldRepaint(_BeachPainter old) => false;
}
