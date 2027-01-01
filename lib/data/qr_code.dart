import 'dart:convert';

import 'models.dart';

/// The code on the organiser's phone is a signed text. Its content says whether it is for checking in
/// or out, so one scan button is enough. The server checks the signature and the age of the code.
class QrCode {
  const QrCode(this.token, {required this.isCheckIn});
  final String token;
  final bool isCheckIn;

  /// Null when it is some other QR code.
  static QrCode? parse(String text) {
    final token = text.trim(), parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final claims = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1])))) as Json;
      if (claims['eventId'] is! String) return null;
      return switch (claims['action']) {
        'checkin' => QrCode(token, isCheckIn: true),
        'checkout' => QrCode(token, isCheckIn: false),
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }
}
