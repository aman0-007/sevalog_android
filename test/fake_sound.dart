import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noctule/noctule.dart';

/// The Android side of Noctule: a loudspeaker and a microphone that do what the test says.
class FakeSound {
  FakeSound() {
    _messenger.setMockMethodCallHandler(_channel, _onCall);
    // The package lives as long as the app, so its last test is forgotten first
    Noctule.instance.configure().ignore();
    addTearDown(() => _messenger.setMockMethodCallHandler(_channel, null));
  }

  static const _channel = MethodChannel('noctule');
  static TestDefaultBinaryMessenger get _messenger => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// What is in the way, such as `speakerMuted`.
  String? problem;
  final _open = <String, int>{};
  final arguments = <String, Map<Object?, Object?>>{};

  bool isOpen(String method) => _open.containsKey(method);

  Future<Object?> _onCall(MethodCall call) async {
    if (call.method == 'requestMicrophone') return problem != 'microphonePermissionMissing';
    if (call.method == 'cancel') _open.removeWhere((_, id) => id == call.arguments);
    if (call.method != 'start') return null;
    final {'id': int id, 'method': String method, 'arguments': Map<Object?, Object?> sent} = call.arguments as Map;
    _open[method] = id;
    arguments[method] = sent;
    if (method == 'configure') unawaited(end(method));
    if (method == 'preflight') unawaited(end(method, problem == null ? null : {'code': problem, 'advice': 'Fix it.'}));
    if (method == 'stop') {
      unawaited(end(method));
      for (final other in _open.keys.toList()) {
        unawaited(_send(other, 'error', {'code': 'cancelled', 'message': 'Stopped'}, last: true));
      }
    }
    return null;
  }

  Future<void> end(String method, [Object? value]) => _send(method, 'done', value, last: true);

  /// The member's phone is at this step.
  Future<void> step(String step, {int attempt = 1}) =>
      _send('sendToken', 'value', {'step': step, 'attempt': attempt, 'part': 1, 'parts': 1});

  /// How the member's hello ended.
  Future<void> answer(String status) => end('sendToken', {'status': status, 'error': null});

  /// The organiser's phone hears a hello.
  Future<void> hear(int number, {String type = 'accepted'}) => _send('listen', 'value', {'type': type, 'subjectId': number});

  Future<void> _send(String method, String type, Object? value, {bool last = false}) {
    final id = last ? _open.remove(method) : _open[method];
    return _messenger.handlePlatformMessage(
      _channel.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall('event', {'id': id, 'type': type, 'value': value})),
      (_) {},
    );
  }
}
