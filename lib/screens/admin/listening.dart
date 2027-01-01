import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noctule/noctule.dart';

import '../../app.dart';
import '../../data/admin_api.dart';
import '../../data/api.dart';
import '../../data/sound.dart';
import '../../theme.dart';
import '../../widgets/buddy.dart';
import '../../widgets/hello.dart';

/// Below the QR code: hears members who say hi by sound, one after another, while the code is shown.
class ListeningCard extends StatefulWidget {
  const ListeningCard({super.key, required this.eventId, required this.checkIn, required this.onCounted});
  final String eventId;
  final bool checkIn;

  /// Somebody was checked in or out.
  final VoidCallback onCounted;

  @override
  State<ListeningCard> createState() => _ListeningCardState();
}

typedef _News = ({String title, String text, bool isGood});

class _ListeningCardState extends State<ListeningCard> {
  static const _newsTime = Duration(seconds: 7);

  late final _settings = Services.of(context).settings;
  late final AppLifecycleListener _life;
  late bool _on = _settings.listens;
  StreamSubscription<GateEvent>? _hellos;
  StreamSubscription<AudioProblem?>? _pauses;
  Timer? _newsEnd;
  _News? _news;
  SoundProblem? _problem;
  bool _ready = false;

  /// Counts starts and stops, so that an older start knows that it is not wanted any more.
  int _run = 0;

  /// One after another, in the order they were heard.
  Future<void> _checks = Future.value();

  @override
  void initState() {
    super.initState();
    // Android gives an app in the background silence
    _life = AppLifecycleListener(onHide: _stop, onShow: () => _on ? _start() : null);
    WidgetsBinding.instance.addPostFrameCallback((_) => _on ? _start() : null);
  }

  @override
  void didUpdateWidget(ListeningCard old) {
    super.didUpdateWidget(old);
    if (old.checkIn != widget.checkIn) _clearNews();
  }

  @override
  void dispose() {
    _life.dispose();
    _newsEnd?.cancel();
    _stop();
    super.dispose();
  }

  void _clearNews() {
    _newsEnd?.cancel();
    _news = null;
  }

  Future<void> _stop() async {
    _run++;
    _ready = false;
    final (hellos, pauses) = (_hellos, _pauses);
    _hellos = null;
    _pauses = null;
    await hellos?.cancel();
    await pauses?.cancel();
  }

  Future<void> _start() async {
    await _stop();
    if (!mounted) return;
    final run = _run, api = Services.of(context).api;
    setState(() => _problem = null);
    try {
      await SoundProblem.check();
      if (run != _run) return;
      final key = await api.soundKey(widget.eventId);
      if (run != _run) return;
      // The server knows who was there before: the QR code and other organisers count, too
      _hellos = Noctule.instance.listen([key], singleUse: false).listen(_hear, onError: _fail, cancelOnError: true);
      _pauses = Noctule.instance.interruptions().listen(
        (problem) => mounted ? setState(() => _ready = problem == null) : null,
        onError: (_) {},
      );
      setState(() => _ready = true);
    } catch (error) {
      if (run == _run) _fail(error);
    }
  }

  void _fail(Object error) {
    _stop().ignore();
    if (!mounted) return;
    setState(() => _problem = error is ApiException ? SoundProblem('That did not work', error.message) : SoundProblem.of(error));
  }

  void _toggle(bool on) {
    HapticFeedback.selectionClick();
    _settings.setListens(on).ignore();
    setState(() {
      _on = on;
      _problem = null;
      _clearNews();
    });
    on ? _start() : _stop();
  }

  void _hear(GateEvent event) {
    if (event.type == GateEventType.accepted) {
      final checkIn = widget.checkIn;
      _checks = _checks.then((_) => _check(event.subjectId!, checkIn));
    } else if (event.type == GateEventType.expired) {
      _tell((title: 'Their clock is off', text: 'Ask them to set date and time to automatic, or to scan the code.', isGood: false));
    }
  }

  Future<void> _check(int number, bool checkIn) async {
    if (!mounted) return;
    try {
      final person = await Services.of(context).api.soundCheck(widget.eventId, number, checkIn: checkIn);
      if (!mounted) return;
      if (!person.already) widget.onCounted();
      _tell((
        title: checkIn ? 'Hi, ${person.firstName}!' : 'Bye, ${person.firstName}!',
        text: switch ((checkIn, person.already)) {
          (true, false) => '${person.name} is here now.',
          (true, true) => '${person.name} was checked in before.',
          (false, false) => '${person.name} is checked out.',
          (false, true) => '${person.name} was checked out before.',
        },
        isGood: true,
      ));
    } on ApiException catch (error) {
      _tell((title: 'Heard, but not counted', text: error.message, isGood: false));
    }
  }

  void _tell(_News news) {
    if (!mounted) return;
    _newsEnd?.cancel();
    setState(() => _news = news);
    news.isGood ? HapticFeedback.mediumImpact().ignore() : HapticFeedback.heavyImpact().ignore();
    // The next person must not take it for their own answer
    _newsEnd = Timer(_newsTime, () => mounted ? setState(() => _news = null) : null);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, tone = context.tone;
    final news = _news, problem = _problem;
    final roomy = MediaQuery.sizeOf(context).width / MediaQuery.textScalerOf(context).scale(1) > 330;
    final color = widget.checkIn ? Brand.green : Brand.red;
    final (title, line) = switch ((problem, news)) {
      (final problem?, _) => (problem.title, problem.text),
      (_, final news?) => (news.title, news.text),
      _ when _ready => ('Listening', 'Members tap “Say hi” and hold their phone close to this one.'),
      _ => ('One moment', 'Your phone gets ready to listen.'),
    };
    final details = !_on
        ? const SizedBox(width: double.infinity)
        : Padding(
            padding: const EdgeInsets.fromLTRB(0, 6, 8, 10),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: text.titleLarge),
                        const SizedBox(height: 3),
                        Text(line, style: text.bodySmall),
                        if (problem != null)
                          TextButton(
                            onPressed: _start,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              foregroundColor: tone.text,
                              textStyle: text.titleMedium?.copyWith(decoration: TextDecoration.underline),
                            ),
                            child: const Text('Try again'),
                          ),
                      ],
                    ),
                  ),
                ),
                if (roomy)
                  SizedBox(
                    width: 46,
                    height: 54,
                    child: HopLine(_ready && news == null && problem == null ? Hops.toRight : Hops.none, color: Brand.yellow),
                  ),
                Buddy(
                  color: color,
                  width: 46,
                  look: const Offset(-1, 0),
                  arms: news?.isGood ?? false ? Arms.up : Arms.down,
                  mood: news?.isGood ?? false
                      ? Mood.joy
                      : news != null || problem != null
                      ? Mood.oops
                      : Mood.happy,
                ),
              ],
            ),
          );
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 10, 8),
      decoration: BoxDecoration(color: tone.card, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _toggle(!_on),
              child: Row(
                children: [
                  Icon(Icons.hearing_rounded, size: 22, color: tone.text),
                  const SizedBox(width: 10),
                  Expanded(child: Text('Listen for “hi”', style: text.titleMedium)),
                  Switch(
                    value: _on,
                    onChanged: _toggle,
                    activeThumbColor: Colors.white,
                    activeTrackColor: Brand.green,
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: tone.soft.withValues(alpha: .45),
                    trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
                  ),
                ],
              ),
            ),
          ),
          isCalm(context)
              ? details
              : AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: details,
                ),
        ],
      ),
    );
  }
}
