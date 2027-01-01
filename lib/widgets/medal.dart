import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/honours.dart';
import '../theme.dart';
import 'buddy.dart';

/// A badge: colourful with ribbons when earned, an outline with a progress line until then.
class Medal extends StatelessWidget {
  const Medal(this.honour, {super.key, required this.earned, this.size = 92, this.progress, this.shine = 0, this.ribbonRoom = true});

  final Honour honour;
  final bool earned;
  final double size;

  /// How far a badge is that is not earned yet, 0 to 1.
  final double? progress;

  /// Leaves room for the ribbons below the medal.
  final bool ribbonRoom;

  /// Position of the light that moves over the medal, 0 to 1.
  final double shine;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size * (ribbonRoom ? 1.16 : .97),
        child: CustomPaint(
          painter: _MedalPainter(honour, earned, progress ?? 0, shine, tone),
          child: Align(
            alignment: Alignment(0, ribbonRoom ? -.27 : -.05),
            child: Icon(honour.icon, size: size * .36, color: earned ? Brand.ink : tone.soft.withValues(alpha: .65)),
          ),
        ),
      ),
    );
  }
}

class _MedalPainter extends CustomPainter {
  const _MedalPainter(this.honour, this.earned, this.progress, this.shine, this.tone);

  final Honour honour;
  final bool earned;
  final double progress, shine;
  final Tone tone;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width * .44;
    final center = Offset(size.width / 2, size.width * .47);
    final shape = medalPath(honour.shape, center, r);
    if (!earned) {
      canvas.drawPath(shape, Paint()..color = tone.card);
      final outline = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = size.width * .045
        ..color = tone.line;
      canvas.drawPath(shape, outline);
      if (progress > 0) {
        final metric = shape.computeMetrics().first;
        canvas.drawPath(metric.extractPath(0, metric.length * progress), outline..color = honour.color);
      }
      return;
    }

    final edge = Color.lerp(honour.color, Brand.ink, .28)!;
    // Ribbons
    for (final side in const [-1, 1]) {
      final x = center.dx + side * r * .42;
      final bottom = size.height * .985;
      canvas.drawPath(
        Path()..addPolygon([
          Offset(x - r * .27, center.dy + r * .5),
          Offset(x + r * .27, center.dy + r * .5),
          Offset(x + r * .27 + side * r * .12, bottom),
          Offset(x + side * r * .12, bottom - r * .2),
          Offset(x - r * .27 + side * r * .12, bottom),
        ], true),
        Paint()..color = side < 0 ? edge : Color.lerp(honour.color, Brand.ink, .14)!,
      );
    }
    // A thick coin: the edge is the same shape, a little lower
    canvas
      ..drawPath(shape.shift(Offset(0, r * .11)), Paint()..color = edge)
      ..drawPath(shape, Paint()..color = honour.color);
    final inner = medalPath(honour.shape, center, r * .74);
    canvas
      ..drawPath(inner.shift(Offset(0, -r * .045)), Paint()..color = edge.withValues(alpha: .45))
      ..drawPath(inner, Paint()..color = honour.inner);
    // Dots on the rim
    final dot = Paint()..color = Colors.white.withValues(alpha: .85);
    if (honour.shape == MedalShape.circle || honour.shape == MedalShape.flower) {
      for (var i = 0; i < 8; i++) {
        final angle = pi / 8 + i * pi / 4;
        canvas.drawCircle(center + Offset(cos(angle), sin(angle)) * r * .835, r * .035, dot);
      }
    }
    // The light
    if (shine > 0 && shine < 1) {
      final x = center.dx - r * 1.8 + shine * r * 3.6;
      canvas
        ..save()
        ..clipPath(shape)
        ..drawPath(
          Path()..addPolygon([
            Offset(x, center.dy - r * 1.2), Offset(x + r * .45, center.dy - r * 1.2), //
            Offset(x - r * .1, center.dy + r * 1.2), Offset(x - r * .55, center.dy + r * 1.2),
          ], true),
          Paint()..color = Colors.white.withValues(alpha: .5),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_MedalPainter old) =>
      old.honour != honour || old.earned != earned || old.progress != progress || old.shine != shine || old.tone != tone;
}

/// The friend of a rank inside a ring that fills up to the next rank.
class RankRing extends StatelessWidget {
  const RankRing({super.key, required this.rank, required this.progress, this.size = 132, this.onTap});

  final Rank rank;
  final double progress;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress),
      duration: Duration(milliseconds: isCalm(context) ? 0 : 1100),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => CustomPaint(
        painter: _RingPainter(value, dark ? Brand.yellow : Brand.ink, (dark ? Colors.white : Brand.ink).withValues(alpha: .13)),
        child: child,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Align(
          alignment: const Alignment(0, .36),
          child: Buddy(
            color: rank.color,
            width: size * .32,
            ratio: 1.25,
            wear: rank.wear,
            lineColor: dark ? Colors.white : Brand.ink,
            arms: rank.wear == Wear.nothing ? Arms.wave : Arms.down,
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.value, this.color, this.track);
  final double value;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * .07;
    final area = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    canvas.drawArc(area, 0, 2 * pi, false, paint..color = track);
    if (value > 0) canvas.drawArc(area, -pi / 2, 2 * pi * value, false, paint..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}
