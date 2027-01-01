import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../app.dart';
import '../../data/admin_api.dart';
import '../../data/api.dart';
import '../../data/outings.dart';
import '../../data/sound.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/page.dart';
import 'listening.dart';

/// The code that volunteers scan. Every code works for 30 seconds only, so a new one comes before that.
class CodeScreen extends StatefulWidget {
  const CodeScreen(this.event, {super.key});
  final Event event;

  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> with WidgetsBindingObserver {
  late bool _checkIn = widget.event.canShowCheckIn(DateTime.now());
  late Event _event = widget.event;
  String? _token, _problem;
  Timer? _next, _expiry;
  int _round = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _awake(true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _renew());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _next?.cancel();
    _expiry?.cancel();
    _awake(false);
    super.dispose();
  }

  /// The phone must not go dark while people are waiting to scan.
  void _awake(bool on) => WakelockPlus.toggle(enable: on).catchError((Object error) => debugPrint('Screen: $error'));

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _renew();
  }

  Future<void> _renew() async {
    _next?.cancel();
    if (!mounted) return;
    final round = ++_round, api = Services.of(context).api;
    var wait = const Duration(seconds: 5);
    try {
      final code = await api.qrCode(widget.event.id, checkIn: _checkIn);
      if (!mounted || round != _round) return;
      _expiry?.cancel();
      // An old code would only bring error messages
      _expiry = Timer(const Duration(seconds: 29), () => mounted ? setState(() => _token = null) : null);
      wait = code.fresh;
      setState(() {
        _token = code.token;
        _problem = null;
      });
      await _count();
    } on ApiException catch (error) {
      if (mounted && round == _round) setState(() => _problem = error.message);
    }
    if (mounted && round == _round) _next = Timer(wait, _renew);
  }

  /// How many are here now.
  Future<void> _count() async {
    final event = await Services.of(context).api.event(widget.event.id);
    if (mounted) setState(() => _event = event);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme, tone = context.tone;
    final here = _event.guests.where((x) => x.status == 'present').length;
    final gone = _event.guests.where((x) => x.checkedOutAt != null).length;
    final all = here + _event.guests.where((x) => x.status == 'registered').length;
    return FormPage(
      header: const Align(alignment: Alignment.centerLeft, child: BackArrow()),
      children: [
        PageTitle(_event.title),
        const SizedBox(height: 18),
        Segments(
          options: const {true: 'Arriving', false: 'Leaving'},
          value: _checkIn,
          onTap: (x) {
            setState(() {
              _checkIn = x;
              _token = _problem = null;
            });
            _renew();
          },
        ),
        // Always dark on white, so that every camera can read it
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: _checkIn ? Brand.green : Brand.red, width: 8),
          ),
          child: AspectRatio(
            aspectRatio: 1,
            child: _token == null
                ? Center(
                    child: _problem == null
                        ? const CircularProgressIndicator(color: Brand.ink)
                        : const Icon(Icons.qr_code_rounded, size: 72, color: Color(0xFFBBBBBB)),
                  )
                : QrImageView(
                    data: _token!,
                    padding: EdgeInsets.zero,
                    semanticsLabel: _checkIn ? 'Code for checking in' : 'Code for checking out',
                  ),
          ),
        ),
        const SizedBox(height: 18),
        if (_problem != null)
          Notice(_problem!, isError: true)
        else
          Text(
            _checkIn ? '$here of $all are here' : '$gone of $here have checked out',
            textAlign: TextAlign.center,
            style: text.titleLarge,
          ),
        const SizedBox(height: 8),
        Text(
          'The code changes by itself. A picture of it does not work.',
          textAlign: TextAlign.center,
          style: text.bodyMedium?.copyWith(color: tone.soft),
        ),
        if (hasSound) ...[
          const SizedBox(height: 18),
          ListeningCard(
            eventId: widget.event.id,
            checkIn: _checkIn,
            onCounted: () => _count().catchError((Object error) => debugPrint('Count: $error')),
          ),
        ],
      ],
    );
  }
}
