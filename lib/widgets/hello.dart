import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'buddy.dart';

/// Where the sound goes in a picture.
enum Hops { none, toRight, toLeft }

/// A hello on its way: dots that hop from one friend to the other.
class HopLine extends StatefulWidget {
  const HopLine(this.hops, {super.key, required this.color});
  final Hops hops;
  final Color color;

  @override
  State<HopLine> createState() => _HopLineState();
}

class _HopLineState extends State<HopLine> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

  void _run() {
    if (isCalm(context) || widget.hops == Hops.none) {
      _time
        ..stop()
        ..value = .2;
    } else if (!_time.isAnimating) {
      _time.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _run();
  }

  @override
  void didUpdateWidget(HopLine old) {
    super.didUpdateWidget(old);
    _run();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(size: Size.infinite, painter: _HopPainter(_time, widget.hops, widget.color)),
    ),
  );
}

class _HopPainter extends CustomPainter {
  _HopPainter(this.time, this.hops, this.color) : super(repaint: time);
  final Animation<double> time;
  final Hops hops;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (hops == Hops.none) return;
    final dots = max(3, size.width ~/ 20), radius = size.width < 80 ? 4.5 : 6.5;
    final bounces = dots * 2 / 3, floor = size.height - 8, height = min(size.height - 16, 46.0);
    for (var i = 0; i < dots; i++) {
      final way = (i + time.value) / dots;
      final x = size.width * (hops == Hops.toRight ? way : 1 - way);
      final bounce = sin(way * bounces * pi).abs();
      // Small where it leaves and where it arrives
      final grown = min(1.0, min(way, 1 - way) * 7);
      canvas.drawCircle(Offset(x, floor - bounce * height), radius * grown, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_HopPainter old) => old.hops != hops || old.color != color;
}

enum HelloScene { saying, listening, heard, met, missed }

/// Two friends say hi: the member at the left, the organiser at the right. When it worked they meet in the middle.
class HelloPicture extends StatelessWidget {
  const HelloPicture(this.scene, {super.key, required this.arriving});
  final HelloScene scene;

  /// The organiser has the colour of the frame around the QR code.
  final bool arriving;

  @override
  Widget build(BuildContext context) {
    final met = scene == HelloScene.met, small = MediaQuery.sizeOf(context).height < 680;
    final still = Duration(milliseconds: isCalm(context) ? 0 : 480);
    return Container(
      height: small ? 196 : 236,
      decoration: BoxDecoration(color: context.tone.hero, borderRadius: BorderRadius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, box) {
          // Close enough for the hands to touch
          final near = min(1.0, 88 / (box.maxWidth - 133));
          return Stack(
            children: [
              Positioned(
                left: box.maxWidth * .3,
                right: box.maxWidth * .3,
                top: small ? 10 : 40,
                height: 92,
                child: HopLine(switch (scene) {
                  HelloScene.saying => Hops.toRight,
                  HelloScene.listening => Hops.toLeft,
                  _ => Hops.none,
                }, color: scene == HelloScene.saying ? Brand.yellow : _organiser),
              ),
              AnimatedAlign(
                alignment: Alignment(met ? -near : -1, 1),
                duration: still,
                curve: Curves.easeOutBack,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Buddy(
                    color: Brand.yellow,
                    width: 70,
                    look: const Offset(1, 0),
                    arms: switch (scene) {
                      HelloScene.saying => Arms.wave,
                      HelloScene.met => Arms.up,
                      _ => Arms.down,
                    },
                    mood: switch (scene) {
                      HelloScene.met || HelloScene.saying => Mood.joy,
                      HelloScene.missed => Mood.oops,
                      _ => Mood.happy,
                    },
                  ),
                ),
              ),
              AnimatedAlign(
                alignment: Alignment(met ? near : 1, 1),
                duration: still,
                curve: Curves.easeOutBack,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Buddy(
                    color: _organiser,
                    width: 70,
                    ratio: 1.7,
                    look: scene == HelloScene.missed ? const Offset(1, -1) : const Offset(-1, 0),
                    arms: switch (scene) {
                      HelloScene.listening || HelloScene.heard => Arms.wave,
                      HelloScene.met => Arms.up,
                      _ => Arms.down,
                    },
                    mood: met ? Mood.joy : Mood.happy,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Color get _organiser => arriving ? Brand.green : Brand.red;
}
