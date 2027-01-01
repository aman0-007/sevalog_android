import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../app.dart';
import '../data/api.dart';
import '../data/member_api.dart';
import '../data/models.dart';
import '../data/qr_code.dart';
import '../theme.dart';
import '../widgets/buddy.dart';
import '../widgets/common.dart';

/// Checks in or out with the code on the organiser's phone.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, this.camera});

  /// Tests have no camera.
  final Widget Function(ValueChanged<String> onCode)? camera;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool _busy = false;
  String? _problem;

  /// A code that was refused. The camera still sees it many times a second.
  String? _refused;
  ({bool isCheckIn, double hours})? _done;

  Future<void> _onCode(String text) async {
    if (_busy || _done != null || text == _refused) return;
    final code = QrCode.parse(text);
    if (code == null) {
      setState(() {
        _refused = text;
        _problem = 'This is a different QR code. Please scan the one on the organiser’s phone.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      final hours = await Services.of(context).api.scan(code);
      HapticFeedback.mediumImpact().ignore();
      if (mounted) setState(() => _done = (isCheckIn: code.isCheckIn, hours: hours));
    } on ApiException catch (error) {
      // Without a connection the same code may be tried again
      _refused = error.isOffline ? null : text;
      if (mounted) {
        setState(() => _problem = error.code == 'QR_EXPIRED' ? 'This code was too old. Please scan the new one.' : error.message);
      }
      if (error.isOffline) await Future<void>.delayed(const Duration(seconds: 2));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final done = _done;
    if (done != null) {
      return CheckedPage(isCheckIn: done.isCheckIn, hours: done.hours);
    }
    return FormPage(
      header: const Align(alignment: Alignment.centerLeft, child: BackArrow()),
      children: [
        Semantics(header: true, child: Text('Scan the code', style: text.headlineMedium)),
        const SizedBox(height: 6),
        Text('The organiser shows it on their phone.', style: text.bodyLarge?.copyWith(color: context.tone.soft)),
        const SizedBox(height: 20),
        ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: AspectRatio(
            aspectRatio: 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: Colors.black, child: widget.camera?.call(_onCode) ?? _Camera(_onCode)),
                if (_busy)
                  const ColoredBox(
                    color: Colors.black54,
                    child: Center(child: CircularProgressIndicator(color: Colors.white)),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (_problem != null) Notice(_problem!, isError: true),
      ],
    );
  }
}

/// It worked: said after a scan and after a hello by sound.
class CheckedPage extends StatelessWidget {
  const CheckedPage({super.key, required this.isCheckIn, required this.hours, this.picture});
  final bool isCheckIn;
  final double hours;
  final Widget? picture;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return FormPage(
      footer: AppButton('Done', onTap: () => Navigator.pop(context)),
      children: [
        SizedBox(height: picture == null ? 90 : 60),
        picture ??
            Center(
              child: Buddy(color: isCheckIn ? Brand.green : Brand.red, width: 120, arms: Arms.up, mood: Mood.joy),
            ),
        const SizedBox(height: 34),
        Semantics(
          liveRegion: true,
          child: Text(
            isCheckIn
                ? 'You’re here!'
                : hours > 0
                ? '${hoursText(hours)} hours are yours'
                : 'You’re checked out',
            textAlign: TextAlign.center,
            style: text.displaySmall,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          isCheckIn ? 'Please check out before you leave, so that your hours count.' : 'Thank you for today. Get home safely.',
          textAlign: TextAlign.center,
          style: text.bodyLarge?.copyWith(color: context.tone.soft),
        ),
      ],
    );
  }
}

class _Camera extends StatelessWidget {
  const _Camera(this.onCode);
  final ValueChanged<String> onCode;

  @override
  Widget build(BuildContext context) => MobileScanner(
    onDetect: (found) {
      for (final code in found.barcodes) {
        if (code.rawValue case final value?) onCode(value);
      }
    },
    errorBuilder: (context, error) => Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Text(
          error.errorCode == MobileScannerErrorCode.permissionDenied
              ? 'Humbloo may not use the camera. Please allow it in the settings of your phone.'
              : 'The camera does not work right now. An organiser can also mark you as present by hand.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white),
        ),
      ),
    ),
  );
}
