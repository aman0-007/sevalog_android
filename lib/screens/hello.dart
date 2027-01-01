import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noctule/noctule.dart';

import '../app.dart';
import '../data/api.dart';
import '../data/member_api.dart';
import '../data/outings.dart';
import '../data/sound.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/hello.dart';
import 'scan.dart';

/// Checks in or out without a camera: this phone plays a ticket that is too high to hear,
/// and the organiser's phone listens. The server says whether it counted.
class HelloScreen extends StatefulWidget {
  const HelloScreen(this.event, {super.key});
  final Event event;

  @override
  State<HelloScreen> createState() => _HelloScreenState();
}

class _HelloScreenState extends State<HelloScreen> {
  late final bool _arriving = widget.event.myStatus != 'present';
  late final AppLifecycleListener _life;
  TokenKey? _ticket;
  HelloScene _scene = HelloScene.heard;
  String _status = 'One moment';
  SoundProblem? _problem;
  Event? _done;

  /// Counts the tries, so that a try that was ended does not speak for the next one.
  int _try = 0;

  @override
  void initState() {
    super.initState();
    // Android gives an app in the background silence
    _life = AppLifecycleListener(onHide: _stop, onShow: () => _problem == null && _done == null ? _sayHi() : null);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sayHi());
  }

  @override
  void dispose() {
    _life.dispose();
    _stop();
    super.dispose();
  }

  void _stop() {
    _try++;
    Noctule.instance.stop().ignore();
  }

  Future<void> _sayHi() async {
    if (!mounted) return;
    final now = ++_try, api = Services.of(context).api;
    bool isOld() => !mounted || now != _try;
    setState(() {
      _problem = null;
      _scene = HelloScene.heard;
      _status = 'One moment';
    });
    try {
      await SoundProblem.check();
      if (isOld()) return;
      final ticket = _ticket ??= await api.soundTicket(widget.event.id);
      if (isOld()) return;
      final answer = await Noctule.instance.sendToken(
        ticket,
        onProgress: (step) {
          if (isOld()) return;
          final (scene, status) = _words(step);
          setState(() {
            _scene = scene;
            _status = status;
          });
        },
      );
      if (isOld()) return;
      final heard = answer.status == TicketStatus.verified;
      setState(() {
        _scene = HelloScene.heard;
        _status = heard ? 'Heard you. One moment' : 'One moment';
      });
      // The answer can get lost in the noise, so the server is asked in any case
      final event = await _counted(api, tries: heard ? 12 : 1, isOld: isOld);
      if (isOld()) return;
      if (event == null) throw _reason(answer);
      HapticFeedback.mediumImpact().ignore();
      api.changes.value++;
      setState(() => _done = event);
    } catch (error) {
      if (isOld()) return;
      setState(() {
        _scene = HelloScene.missed;
        _problem = error is ApiException ? SoundProblem('That did not work', error.message) : SoundProblem.of(error);
      });
    }
  }

  static (HelloScene, String) _words(SendProgress step) => switch (step.step) {
    SendStep.waiting => (HelloScene.heard, 'Waiting for a quiet moment'),
    SendStep.playing => (HelloScene.saying, step.attempt > 1 ? 'Saying hi again, louder' : 'Saying hi'),
    SendStep.listening => (HelloScene.listening, 'Listening for the answer'),
  };

  /// This outing once the server has counted the hello. Null when it has not.
  Future<Event?> _counted(Api api, {required int tries, required bool Function() isOld}) async {
    for (var i = 0; i < tries && !isOld(); i++) {
      if (i > 0) await Future<void>.delayed(const Duration(seconds: 1));
      try {
        final event = (await api.outings()).where((x) => x.id == widget.event.id).firstOrNull;
        if (event != null && (_arriving ? event.myStatus == 'present' : event.checkedOutAt != null)) return event;
      } on ApiException catch (error) {
        if (!error.isOffline) rethrow;
      }
    }
    return null;
  }

  static SoundProblem _reason(TicketResult answer) => switch (answer.status) {
    TicketStatus.verified => const SoundProblem('They heard you', 'Please look at the organiser’s phone. It says whether it counted.'),
    TicketStatus.expired => const SoundProblem(
      'Your clock is off',
      'Please set the date and time of your phone to automatic, and try again.',
    ),
    TicketStatus.channelBusy => const SoundProblem('It is too loud here', 'Please try again in a quieter spot, or scan the code.'),
    TicketStatus.failed when answer.error != null => SoundProblem.of(answer.error!),
    _ => const SoundProblem('Nobody heard you', 'Please hold the phones closer, without a thick case, and try again.'),
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, problem = _problem;
    if (_done case final event?) {
      return CheckedPage(
        isCheckIn: _arriving,
        hours: event.myHours,
        picture: HelloPicture(HelloScene.met, arriving: _arriving),
      );
    }
    return FormPage(
      header: const Align(alignment: Alignment.centerLeft, child: BackArrow()),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          if (problem != null) AppButton('Say hi again', onTap: _sayHi, kind: ButtonKind.accent),
          AppButton(
            'Scan the code',
            kind: ButtonKind.quiet,
            icon: Icons.qr_code_scanner_rounded,
            onTap: () => Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => const ScanScreen())),
          ),
        ],
      ),
      children: [
        HelloPicture(_scene, arriving: _arriving),
        const SizedBox(height: 26),
        Semantics(
          liveRegion: true,
          child: Column(
            children: [
              Text(problem?.title ?? 'Hold the phones close', textAlign: TextAlign.center, style: text.headlineMedium),
              const SizedBox(height: 8),
              Text(
                problem?.text ?? 'Your phone says hi to the organiser’s phone. The sound is too high for most people to hear.',
                textAlign: TextAlign.center,
                style: text.bodyLarge?.copyWith(color: context.tone.soft),
              ),
            ],
          ),
        ),
        if (problem == null) ...[
          const SizedBox(height: 22),
          Semantics(
            liveRegion: true,
            child: Text(_status, textAlign: TextAlign.center, style: text.titleMedium),
          ),
        ],
      ],
    );
  }
}
