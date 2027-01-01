import 'package:flutter/foundation.dart';
import 'package:noctule/noctule.dart';

/// Whether this phone can say hi by sound. There is no iPhone version of Noctule yet; iPhones use the QR code.
bool get hasSound => defaultTargetPlatform == TargetPlatform.android;

/// What is in the way of the sound, in words that help.
class SoundProblem implements Exception {
  const SoundProblem(this.title, this.text);

  factory SoundProblem.of(Object error) => switch (error) {
    SoundProblem() => error,
    NoctuleException(:final problem?) => SoundProblem._phone(problem),
    _ => const SoundProblem('That did not work', 'Please try again, or use the QR code.'),
  };

  factory SoundProblem._phone(AudioProblem problem) => switch (problem.code) {
    AudioProblemCode.microphonePermissionMissing => const SoundProblem(
      'Humbloo cannot hear yet',
      'Please allow the microphone in the settings of your phone. Nothing is recorded.',
    ),
    AudioProblemCode.audioRouteBlocked => const SoundProblem(
      'Headphones are connected',
      'Please disconnect them. The sound has to come out of the phone.',
    ),
    AudioProblemCode.speakerMuted => const SoundProblem('Your phone is on mute', 'Please turn up the media volume and try again.'),
    AudioProblemCode.audioFocusLost || AudioProblemCode.microphoneUnavailable || AudioProblemCode.playbackStopped => const SoundProblem(
      'Another app uses the sound',
      'Please end the call or close that app, and try again.',
    ),
    _ => SoundProblem('That did not work', problem.advice),
  };

  final String title, text;

  /// Asks for the microphone if needed. Throws a [SoundProblem] when something is in the way.
  static Future<void> check() async {
    await Noctule.instance.requestMicrophone();
    final problem = await Noctule.instance.preflight();
    if (problem != null) throw SoundProblem._phone(problem);
  }
}
