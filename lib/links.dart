import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

final privacyPage = Uri.parse('https://sai9.tech/frontend/privacy.html');

/// The numbers for organisers, and the page that shows whether a certificate is real.
final statisticsPage = Uri.parse('https://sai9.tech/admin');
Uri verifyPage(String certificateId) => Uri.https('sai9.tech', '/frontend/verify.html', {'id': certificateId});

/// The link an organiser wrote, or a search for the place.
Future<void> openMap(String? link, String place) =>
    openPage((link == null ? null : Uri.tryParse(link)) ?? Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': place}));

/// Opens a page in the browser of the phone.
Future<void> openPage(Uri page) async {
  try {
    await launchUrl(page, mode: LaunchMode.externalApplication);
  } catch (error) {
    debugPrint('Could not open $page: $error');
  }
}
