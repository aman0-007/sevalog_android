import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../app.dart';
import '../data/member_api.dart';
import '../data/models.dart';
import '../data/people.dart';
import '../links.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/page.dart';
import 'home.dart';

class CertificatesScreen extends StatelessWidget {
  const CertificatesScreen({super.key});

  @override
  Widget build(BuildContext context) => LoadPage(
    title: 'Certificates',
    load: Services.of(context).api.certificates,
    builder: (context, all) => [
      for (final x in all)
        CardRow(
          title: x.title,
          lines: ['${hoursText(x.hours)} hours · ${dayText(indianClock(x.issuedAt))}'],
          leading: Icon(x.isMaster ? Icons.workspace_premium_rounded : Icons.description_outlined, size: 30),
          onTap: () => open<void>(context, CertificateScreen(x)),
        ),
      if (all.isEmpty) const Nothing('You get a certificate for every outing that is over, and a big one for 60 hours.'),
    ],
  );
}

class CertificateScreen extends StatelessWidget {
  CertificateScreen(this.certificate, {super.key});
  final Certificate certificate;
  final _paper = GlobalKey();

  Future<void> _share() async {
    final box = _paper.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final picture = await box.toImage(pixelRatio: 2000 / box.size.width);
    final bytes = (await picture.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    picture.dispose();
    final name = 'Humbloo-${certificate.id.substring(0, 8)}.png';
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(bytes, mimeType: 'image/png')],
        fileNameOverrides: [name],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FormPage(
    header: const Align(alignment: Alignment.centerLeft, child: BackArrow()),
    footer: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Builder(
          builder: (context) => AppButton(
            'Save or share',
            icon: Icons.ios_share_rounded,
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await _share();
              } catch (_) {
                say(messenger, 'The picture could not be made. Please try again.', isError: true);
              }
            },
          ),
        ),
        TextLink(
          'Copy the link that proves it',
          onTap: () async {
            final messenger = ScaffoldMessenger.of(context);
            await Clipboard.setData(ClipboardData(text: '${verifyPage(certificate.id)}'));
            say(messenger, 'Copied.');
          },
        ),
      ],
    ),
    children: [
      const SizedBox(height: 14),
      RepaintBoundary(key: _paper, child: _Paper(certificate)),
    ],
  );
}

/// The certificate itself. It is always light and never grows with the letters of the phone.
class _Paper extends StatelessWidget {
  const _Paper(this.certificate);
  final Certificate certificate;

  @override
  Widget build(BuildContext context) {
    final text = appTheme(Brightness.light).textTheme;
    final words = certificate.description ?? 'for helping at ${certificate.title}.';
    return MediaQuery.withNoTextScaling(
      child: FittedBox(
        child: Container(
          width: 420,
          padding: const EdgeInsets.fromLTRB(30, 34, 30, 28),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: certificate.isMaster ? Brand.yellow : Brand.ink, width: 10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Sri Sathya Sai Seva Organisations,\nChembur Samithi',
                style: text.bodySmall?.copyWith(color: Brand.ink, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 34),
              Text(certificate.isMaster ? 'Sixty hours of seva' : 'Thank you', style: text.displaySmall),
              const SizedBox(height: 18),
              Text(certificate.name, style: text.headlineMedium?.copyWith(color: Brand.blue)),
              const SizedBox(height: 10),
              Text.rich(TextSpan(children: _spans(words)), style: text.bodyLarge),
              const SizedBox(height: 30),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${hoursText(certificate.hours)} hours', style: text.titleLarge),
                        Text(dayText(indianClock(certificate.issuedAt)), style: text.bodyMedium),
                        Text('No. ${certificate.id.split('-').first.toUpperCase()}', style: text.bodySmall),
                      ],
                    ),
                  ),
                  Column(
                    children: [
                      QrImageView(data: '${verifyPage(certificate.id)}', size: 92, padding: EdgeInsets.zero),
                      const SizedBox(height: 4),
                      Text('Scan to check', style: text.bodySmall?.copyWith(fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The server marks important words with <strong>.
  static List<TextSpan> _spans(String html) {
    var bold = false;
    final spans = <TextSpan>[];
    html.splitMapJoin(
      RegExp('<(/?)([a-zA-Z]+)[^>]*>'),
      onMatch: (match) {
        if (const ['strong', 'b'].contains(match[2]!.toLowerCase())) bold = match[1]!.isEmpty;
        return '';
      },
      onNonMatch: (part) {
        final plain = part
            .replaceAll('&lt;', '<')
            .replaceAll('&gt;', '>')
            .replaceAll('&quot;', '"')
            .replaceAll(RegExp('&#0?39;'), "'")
            .replaceAll('&amp;', '&');
        spans.add(
          TextSpan(
            text: plain,
            style: bold ? const TextStyle(fontWeight: FontWeight.w700) : null,
          ),
        );
        return '';
      },
    );
    return spans;
  }
}
