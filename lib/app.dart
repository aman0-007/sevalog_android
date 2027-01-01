import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'data/api.dart';
import 'data/models.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/intro.dart';
import 'screens/shell.dart';
import 'screens/welcome.dart';
import 'settings.dart';
import 'theme.dart';

/// Gives every screen the server and the settings.
class Services extends InheritedWidget {
  const Services({super.key, required this.api, required this.settings, required super.child});
  final Api api;
  final Settings settings;

  static Services of(BuildContext context) => context.getInheritedWidgetOfExactType<Services>()!;

  @override
  bool updateShouldNotify(Services old) => false;
}

class HumblooApp extends StatefulWidget {
  const HumblooApp({super.key, required this.api, required this.settings});
  final Api api;
  final Settings settings;

  @override
  State<HumblooApp> createState() => _HumblooAppState();
}

class _HumblooAppState extends State<HumblooApp> {
  final _navigator = GlobalKey<NavigatorState>();
  String? _userId;

  @override
  void initState() {
    super.initState();
    _userId = widget.api.sessions.value?.user.id;
    widget.api.sessions.addListener(_onSession);
  }

  @override
  void dispose() {
    widget.api.sessions.removeListener(_onSession);
    super.dispose();
  }

  /// Signing in or out closes the pages that are open, and the first page shows the right screen.
  void _onSession() {
    final userId = widget.api.sessions.value?.user.id;
    if (userId == _userId) return;
    _userId = userId;
    _navigator.currentState?.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) => Services(
    api: widget.api,
    settings: widget.settings,
    child: ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) => MaterialApp(
        title: 'Humbloo',
        debugShowCheckedModeBanner: false,
        navigatorKey: _navigator,
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        themeMode: widget.settings.theme,
        home: ValueListenableBuilder<Session?>(
          valueListenable: widget.api.sessions,
          builder: (context, session, _) => AnimatedSwitcher(
            duration: Duration(milliseconds: isCalm(context) ? 0 : 350),
            child: switch (session) {
              Session(:final user) when user.isAdmin => AdminShell(key: ValueKey(user.id)),
              Session(:final user) => MemberShell(key: ValueKey(user.id)),
              null when !widget.settings.introSeen => const IntroScreen(key: ValueKey('intro')),
              null => const WelcomeScreen(key: ValueKey('welcome')),
            },
          ),
        ),
      ),
    ),
  );
}

/// Opens a page. It slides in as is usual on the phone.
Future<T?> open<T>(BuildContext context, Widget page) => Navigator.push<T>(context, MaterialPageRoute(builder: (_) => page));

void registerFontLicence() => LicenseRegistry.addLicense(() async* {
  yield const LicenseEntryWithLineBreaks(
    ['Familjen Grotesk'],
    'Copyright 2021 The Familjen Grotesk Project Authors (https://github.com/Familjen-Sthlm/Familjen-Grotesk)\n\n'
    'Licensed under the SIL Open Font License, Version 1.1. https://openfontlicense.org',
  );
});
