import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/api.dart';
import '../data/models.dart';
import '../theme.dart';
import 'badges.dart';
import 'home.dart';
import 'profile.dart';

/// What the three tabs show. All of them use the same dashboard.
class DashboardState {
  const DashboardState({this.dashboard, this.saved = false, this.problem});
  final Dashboard? dashboard;

  /// An older answer, because there is no connection.
  final bool saved;
  final String? problem;
}

/// The signed-in part of the app, with the tabs at the bottom.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _tab = 0;
  DashboardState _state = const DashboardState();
  DateTime? _loadedAt;
  Future<void>? _loading;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Hours may have been added while the app was in the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final at = _loadedAt;
    if (state == AppLifecycleState.resumed && (at == null || DateTime.now().difference(at) > const Duration(minutes: 1))) _load();
  }

  Future<void> _load() => _loading ??= _fetch().whenComplete(() => _loading = null);

  Future<void> _fetch() async {
    final api = Services.of(context).api;
    final userDone = api.refreshUser().catchError((_) {});
    try {
      final answer = await api.dashboard();
      if (!mounted) return;
      _loadedAt = answer.saved ? null : DateTime.now();
      setState(() => _state = DashboardState(dashboard: answer.dashboard, saved: answer.saved));
    } on ApiException catch (error) {
      if (mounted) setState(() => _state = DashboardState(dashboard: _state.dashboard, saved: _state.saved, problem: error.message));
    }
    await userDone;
  }

  static const _tabs = [
    ('Home', Icons.home_outlined, Icons.home_rounded),
    ('Badges', Icons.emoji_events_outlined, Icons.emoji_events_rounded),
    ('You', Icons.person_outline_rounded, Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final tone = context.tone, text = Theme.of(context).textTheme;
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _tab = 0);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: IndexedStack(
                index: _tab,
                sizing: StackFit.expand,
                children: [
                  HomeTab(state: _state, onRefresh: _load, onBadges: () => setState(() => _tab = 1)),
                  BadgesTab(state: _state, onRefresh: _load),
                  const ProfileTab(),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: tone.page,
            border: Border(top: BorderSide(color: tone.line)),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                for (final (i, (label, icon, active)) in _tabs.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == _tab,
                      child: InkResponse(
                        radius: 48,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _tab = i);
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(top: 7, bottom: 8),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 2,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                                decoration: BoxDecoration(
                                  color: i == _tab ? Brand.yellow : Brand.yellow.withValues(alpha: 0),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(i == _tab ? active : icon, size: 25, color: i == _tab ? Brand.ink : tone.soft),
                              ),
                              Text(
                                label,
                                style: text.bodySmall?.copyWith(
                                  fontWeight: i == _tab ? FontWeight.w700 : FontWeight.w500,
                                  color: i == _tab ? tone.text : tone.soft,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The list of a tab: pull down to load again.
class TabPage extends StatelessWidget {
  const TabPage({super.key, required this.children, this.onRefresh});
  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
      children: children,
    );
    return onRefresh == null
        ? list
        : RefreshIndicator(onRefresh: onRefresh!, color: context.tone.onButton, backgroundColor: context.tone.button, child: list);
  }
}
