import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/honours.dart';
import '../theme.dart';

enum Arms { down, wave, up, hug, hidingEyes }

enum Mood { happy, joy, oops }

/// The friend from the logo: a round top, two eyes and a smile. It blinks, looks around and jumps when tapped.
class Buddy extends StatefulWidget {
  const Buddy({
    super.key,
    required this.color,
    this.width = 90,
    this.ratio = 1.5,
    this.look = Offset.zero,
    this.arms = Arms.down,
    this.mood = Mood.happy,
    this.wear = Wear.nothing,
    this.lineColor,
    this.onTap,
    this.tappable = true,
  });

  final Color color;

  /// Width of the body. The arms need some more room on both sides.
  final double width;

  /// Height of the body compared with its width.
  final double ratio;

  /// Where the eyes look, from -1 to 1.
  final Offset look;
  final Arms arms;
  final Mood mood;
  final Wear wear;

  /// Colour of the legs; the face is always dark or white, whichever fits the body.
  final Color? lineColor;
  final VoidCallback? onTap;
  final bool tappable;

  Size get size => Size(width * 1.9, width * (ratio + .62));

  @override
  State<Buddy> createState() => _BuddyState();
}

class _BuddyState extends State<Buddy> with TickerProviderStateMixin {
  late final _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 110));
  late final _jump = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  Timer? _nextBlink;
  final _random = Random();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _nextBlink?.cancel();
    if (!isCalm(context)) _plan();
  }

  void _plan() => _nextBlink = Timer(Duration(milliseconds: 2200 + _random.nextInt(3200)), () async {
    if (!mounted) return;
    await _blink.forward().orCancel.catchError((_) {});
    if (!mounted) return;
    await _blink.reverse().orCancel.catchError((_) {});
    if (mounted) _plan();
  });

  void _hop() {
    if (!isCalm(context)) _jump.forward(from: 0);
    widget.onTap?.call();
  }

  @override
  void dispose() {
    _nextBlink?.cancel();
    _blink.dispose();
    _jump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final calm = isCalm(context);
    final pose = _Pose.of(widget.arms, widget.look);
    final picture = TweenAnimationBuilder<_Pose>(
      tween: _PoseTween(end: pose),
      duration: Duration(milliseconds: calm ? 0 : 320),
      curve: Curves.easeOutBack,
      builder: (context, pose, _) => AnimatedBuilder(
        animation: Listenable.merge([_blink, _jump]),
        builder: (context, _) => CustomPaint(
          size: widget.size,
          painter: BuddyPainter(
            color: widget.color,
            width: widget.width,
            ratio: widget.ratio,
            pose: pose,
            mood: widget.mood,
            wear: widget.wear,
            lineColor: widget.lineColor ?? context.tone.text,
            blink: _blink.value,
            jump: _jump.value,
          ),
        ),
      ),
    );
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: widget.tappable ? GestureDetector(behavior: HitTestBehavior.opaque, onTap: _hop, child: picture) : picture,
      ),
    );
  }
}

/// Where the hands and the eyes are, in widths of the body.
@immutable
class _Pose {
  const _Pose(this.left, this.right, this.look);

  factory _Pose.of(Arms arms, Offset look) => switch (arms) {
    Arms.down => _Pose(const Offset(-.3, .46), const Offset(.3, .46), look),
    Arms.wave => _Pose(const Offset(-.3, .46), const Offset(.32, -.62), look),
    Arms.up => _Pose(const Offset(-.3, -.66), const Offset(.3, -.66), look),
    Arms.hug => _Pose(const Offset(-.38, .12), const Offset(.38, .12), look),
    Arms.hidingEyes => _Pose(const Offset(.3, -.34), const Offset(-.3, -.34), look),
  };

  /// From the shoulder to the hand.
  final Offset left, right;
  final Offset look;
}

class _PoseTween extends Tween<_Pose> {
  _PoseTween({super.end});

  @override
  _Pose lerp(double t) =>
      _Pose(Offset.lerp(begin!.left, end!.left, t)!, Offset.lerp(begin!.right, end!.right, t)!, Offset.lerp(begin!.look, end!.look, t)!);
}

class BuddyPainter extends CustomPainter {
  const BuddyPainter({
    required this.color,
    required this.width,
    required this.ratio,
    required this._pose,
    required this.mood,
    required this.wear,
    required this.lineColor,
    required this.blink,
    required this.jump,
  });

  final Color color, lineColor;
  final double width, ratio, blink, jump;
  final _Pose _pose;
  final Mood mood;
  final Wear wear;

  @override
  void paint(Canvas canvas, Size size) {
    final w = width, h = w * ratio, leg = w * .17;
    final face = color == Brand.blue ? Colors.white : Brand.ink;
    final lift = sin(pi * jump) * w * .26;
    final squash = jump == 0 ? 0.0 : sin(2 * pi * jump) * .05;
    canvas
      ..save()
      ..translate(size.width / 2, size.height - w * .03);

    final legs = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w * .075;
    for (final side in const [-1, 1]) {
      final x = side * w * .2;
      canvas.drawPath(
        Path()
          ..moveTo(x, -leg - lift - w * .05)
          ..lineTo(x, -w * .04 - lift * .8)
          ..relativeLineTo(w * .07 * (_pose.look.dx < 0 ? -1 : 1), 0),
        legs,
      );
    }

    canvas
      ..translate(0, -leg - lift)
      ..scale(1 - squash, 1 + squash);
    final body = Path()
      ..moveTo(-w / 2, 0)
      ..lineTo(-w / 2, -h + w / 2)
      ..arcToPoint(Offset(w / 2, -h + w / 2), radius: Radius.circular(w / 2))
      ..lineTo(w / 2, 0)
      ..close();
    final arm = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * .17;
    final hidden = _pose.left.dx > 0;
    final shoulder = -h * .44;
    void arms(Paint paint) {
      for (final (side, hand) in [(-1.0, _pose.left), (1.0, _pose.right)]) {
        final from = Offset(side * (w / 2 - w * .07), shoulder);
        final to = from + hand * w;
        final bend = Offset(from.dx + side * w * (hidden ? .22 : .2), from.dy + hand.dy * w * (hidden ? .7 : .25) + w * .03);
        canvas.drawPath(
          Path()
            ..moveTo(from.dx, from.dy)
            ..quadraticBezierTo(bend.dx, bend.dy, to.dx, to.dy),
          paint,
        );
      }
    }

    if (!hidden) arms(arm);
    canvas.drawPath(body, Paint()..color = color);

    // Eyes and mouth
    final look = Offset(_pose.look.dx * w * .1, _pose.look.dy * w * .06);
    final eyes = -h + w * .5;
    final ink = Paint()..color = face;
    for (final side in const [-1, 1]) {
      final center = look + Offset(side * w * .155, eyes);
      canvas.drawOval(Rect.fromCenter(center: center, width: w * .12, height: max(w * .12 * (1 - blink), w * .03)), ink);
    }
    final line = Paint()
      ..color = face
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = w * .06;
    final mouth = look + Offset(0, eyes + w * .21);
    switch (mood) {
      case Mood.happy:
        canvas.drawPath(
          Path()
            ..moveTo(mouth.dx - w * .16, mouth.dy)
            ..quadraticBezierTo(mouth.dx, mouth.dy + w * .22, mouth.dx + w * .16, mouth.dy),
          line,
        );
      case Mood.joy:
        canvas.drawPath(
          Path()
            ..moveTo(mouth.dx - w * .17, mouth.dy - w * .01)
            ..lineTo(mouth.dx + w * .17, mouth.dy - w * .01)
            ..quadraticBezierTo(mouth.dx, mouth.dy + w * .34, mouth.dx - w * .17, mouth.dy - w * .01)
            ..close(),
          Paint()
            ..color = face
            ..strokeJoin = StrokeJoin.round,
        );
      case Mood.oops:
        canvas.drawPath(
          Path()
            ..moveTo(mouth.dx - w * .13, mouth.dy + w * .09)
            ..quadraticBezierTo(mouth.dx, mouth.dy - w * .04, mouth.dx + w * .13, mouth.dy + w * .09),
          line,
        );
    }

    if (hidden) {
      // A darker edge, so that the hands stand out from the face
      arms(
        Paint()
          ..color = Color.lerp(color, Brand.ink, .16)!
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = w * .23,
      );
      arms(arm);
    }
    _paintWear(canvas, w, h);
    canvas.restore();
  }

  void _paintWear(Canvas canvas, double w, double h) {
    final fill = Paint()..color = color == Brand.yellow ? Brand.red : Brand.yellow;
    final top = -h;
    switch (wear) {
      case Wear.nothing:
        break;
      case Wear.heart:
        // On the chest, and beating for others
        final c = Offset(0, -h * .24), r = w * .17;
        canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy + r)
            ..cubicTo(c.dx - r * 1.9, c.dy - r * .15, c.dx - r * .95, c.dy - r * 1.45, c.dx, c.dy - r * .45)
            ..cubicTo(c.dx + r * .95, c.dy - r * 1.45, c.dx + r * 1.9, c.dy - r * .15, c.dx, c.dy + r),
          Paint()..color = Brand.red,
        );
      case Wear.lamp:
        final ray = Paint()
          ..color = fill.color
          ..strokeCap = StrokeCap.round
          ..strokeWidth = w * .065;
        for (var i = -2; i <= 2; i++) {
          final direction = Offset(sin(i * .55), -cos(i * .55));
          final center = Offset(0, top + w * .5);
          canvas.drawLine(center + direction * w * .62, center + direction * w * .8, ray);
        }
      case Wear.flame:
        canvas.drawPath(
          Path()
            ..moveTo(0, top + w * .06)
            ..cubicTo(-w * .26, top + w * .04, -w * .2, top - w * .18, -w * .06, top - w * .27)
            ..cubicTo(-w * .06, top - w * .16, w * .02, top - w * .2, w * .02, top - w * .42)
            ..cubicTo(w * .2, top - w * .26, w * .28, top + w * .03, 0, top + w * .06),
          Paint()..color = Brand.red,
        );
        canvas.drawOval(Rect.fromCenter(center: Offset(0, top - w * .04), width: w * .14, height: w * .2), Paint()..color = Brand.yellow);
      case Wear.rosette:
        final center = Offset(w * .2, -h * .22);
        canvas.drawPath(
          Path()..addPolygon([
            center, center + Offset(-w * .12, w * .27), center + Offset(0, w * .21), center + Offset(w * .12, w * .27), //
          ], true),
          Paint()..color = Brand.blue,
        );
        canvas
          ..drawPath(medalPath(MedalShape.flower, center, w * .15), fill)
          ..drawCircle(center, w * .07, Paint()..color = Colors.white);
      case Wear.crown:
      case Wear.diamond:
        final crown = Path()
          ..addPolygon([
            Offset(-w * .3, top + w * .14), Offset(-w * .34, top - w * .2), Offset(-w * .15, top - w * .04), Offset(0, top - w * .3), //
            Offset(w * .15, top - w * .04), Offset(w * .34, top - w * .2), Offset(w * .3, top + w * .14),
          ], true);
        canvas
          ..drawPath(crown, fill)
          ..drawPath(
            crown,
            Paint()
              ..color = fill.color
              ..style = PaintingStyle.stroke
              ..strokeJoin = StrokeJoin.round
              ..strokeWidth = w * .06,
          );
        if (wear == Wear.diamond) {
          final center = Offset(0, top + w * .02);
          canvas.drawPath(
            Path()..addPolygon([
              center + Offset(0, -w * .13), center + Offset(w * .11, 0), center + Offset(0, w * .13), center + Offset(-w * .11, 0), //
            ], true),
            Paint()..color = Brand.blue,
          );
        }
    }
  }

  @override
  bool shouldRepaint(BuddyPainter old) =>
      old._pose != _pose ||
      old.blink != blink ||
      old.jump != jump ||
      old.mood != mood ||
      old.wear != wear ||
      old.color != color ||
      old.width != width ||
      old.lineColor != lineColor;
}

/// The outline of a medal.
Path medalPath(MedalShape shape, Offset center, double radius) {
  Path wave(int petals, double depth, [double turn = 0]) {
    final path = Path();
    const steps = 120;
    for (var i = 0; i <= steps; i++) {
      final angle = 2 * pi * i / steps - pi / 2 + turn;
      final r = radius * (1 - depth + depth * cos(petals * (angle + pi / 2 - turn)));
      final point = center + Offset(cos(angle), sin(angle)) * r;
      i == 0 ? path.moveTo(point.dx, point.dy) : path.lineTo(point.dx, point.dy);
    }
    return path..close();
  }

  switch (shape) {
    case MedalShape.circle:
      return Path()..addOval(Rect.fromCircle(center: center, radius: radius * .95));
    case MedalShape.flower:
      return wave(8, .07);
    case MedalShape.star:
      return wave(5, .1);
    case MedalShape.cushion:
      return Path()
        ..addRRect(RRect.fromRectAndRadius(Rect.fromCircle(center: center, radius: radius * .86), Radius.circular(radius * .42)));
    case MedalShape.hexagon:
      // Round corners: each corner is cut by a curve
      final corners = [for (var i = 0; i < 6; i++) center + Offset(sin(i * pi / 3), -cos(i * pi / 3)) * radius * 1.04];
      final path = Path();
      for (var i = 0; i < 6; i++) {
        final corner = corners[i];
        final from = Offset.lerp(corner, corners[(i + 5) % 6], .24)!;
        final to = Offset.lerp(corner, corners[(i + 1) % 6], .24)!;
        i == 0 ? path.moveTo(from.dx, from.dy) : path.lineTo(from.dx, from.dy);
        path.quadraticBezierTo(corner.dx, corner.dy, to.dx, to.dy);
      }
      return path..close();
    case MedalShape.shield:
      final r = radius;
      return Path()
        ..moveTo(center.dx, center.dy - r)
        ..cubicTo(
          center.dx + r * .3,
          center.dy - r * .78,
          center.dx + r * .6,
          center.dy - r * .76,
          center.dx + r * .86,
          center.dy - r * .76,
        )
        ..cubicTo(center.dx + r * .96, center.dy + r * .2, center.dx + r * .6, center.dy + r * .74, center.dx, center.dy + r)
        ..cubicTo(
          center.dx - r * .6,
          center.dy + r * .74,
          center.dx - r * .96,
          center.dy + r * .2,
          center.dx - r * .86,
          center.dy - r * .76,
        )
        ..cubicTo(center.dx - r * .6, center.dy - r * .76, center.dx - r * .3, center.dy - r * .78, center.dx, center.dy - r)
        ..close();
  }
}
