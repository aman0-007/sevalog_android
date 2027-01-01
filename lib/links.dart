import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

final privacyPage = Uri.parse('https://sai9.tech/frontend/privacy.html');

/// Opens a page in the browser of the phone.
Future<void> openPage(Uri page) async {
  try {
    await launchUrl(page, mode: LaunchMode.externalApplication);
  } catch (error) {
    debugPrint('Could not open $page: $error');
  }
}
