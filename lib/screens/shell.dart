import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/api.dart';
import '../data/member_api.dart';
import '../data/models.dart';
import '../data/tasks.dart';
import '../theme.dart';
import 'badges.dart';
import 'home.dart';
import 'outings.dart';
import 'profile.dart';

/// What the home page and the badges show.
class DashboardState {
  const DashboardState({this.dashboard, this.tasks = const [], this.saved = false, this.problem});
  final Dashboard? dashboard;

  /// The open tasks of this member.
  final List<SevaTask> tasks;

  /// An older answer, because there is no connection.
  final bool saved;
  final String? problem;
}

/// The signed-in part of the app for members.
class MemberShell extends StatefulWidget {
  const MemberShell({super.key});

  @override
  State<MemberShell> createState() => _MemberShellState();
}

class _MemberShellState extends State<MemberShell> with WidgetsBindingObserver {
  int _tab = 0;
  DashboardState _state = const DashboardState();
  DateTime? _loadedAt;
  Future<void>? _loading;
  bool _again = false;
  late final _changes = Services.of(context).api.changes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _changes.addListener(_onChange);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _changes.removeListener(_onChange);
    super.dispose();
  }

  /// Hours may have been added while the app was in the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final at = _loadedAt;
    if (state == AppLifecycleState.resumed && (at == null || DateTime.now().difference(at) > const Duration(minutes: 1))) _load();
  }

  void _onChange() {
    // An answer that is on its way may be from before the change
    _again = _loading != null;
    _load();
  }

  Future<void> _load() => _loading ??= _fetch().whenComplete(() {
    _loading = null;
    if (_again && mounted) {
      _again = false;
      _load();
    }
  });

  Future<void> _fetch() async {
    final api = Services.of(context).api;
    final userDone = api.refreshUser().catchError((_) {});
    final me = api.sessions.userId;
    final tasks = api.myTasks().then<List<SevaTask>?>(
      (all) => [
        for (final x in all)
          if (x.assigneeId == me && !x.status.isClosed && x.status != TaskStatus.pendingVerification) x,
      ],
      onError: (_) => null,
    );
    try {
      final answer = await api.dashboard();
      final open = await tasks;
      if (!mounted) return;
      _loadedAt = answer.saved ? null : DateTime.now();
      setState(() => _state = DashboardState(dashboard: answer.dashboard, tasks: open ?? _state.tasks, saved: answer.saved));
    } on ApiException catch (error) {
      if (mounted) {
        setState(
          () => _state = DashboardState(dashboard: _state.dashboard, tasks: _state.tasks, saved: _state.saved, problem: error.message),
        );
      }
    }
    await userDone;
  }

  void _show(int tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) => TabFrame(
    tab: _tab,
    onTab: _show,
    tabs: [
      (
        'Home',
        Icons.home_outlined,
        Icons.home_rounded,
        HomeTab(state: _state, onRefresh: _load, onOutings: () => _show(1), onBadges: () => _show(2)),
      ),
      ('Outings', Icons.event_outlined, Icons.event_rounded, const OutingsTab()),
      ('Badges', Icons.emoji_events_outlined, Icons.emoji_events_rounded, BadgesTab(state: _state, onRefresh: _load)),
      ('You', Icons.person_outline_rounded, Icons.person_rounded, const ProfileTab()),
    ],
  );
}

/// Pages with the tabs at the bottom. Back leads to the first tab before it leaves the app.
class TabFrame extends StatelessWidget {
  const TabFrame({super.key, required this.tab, required this.onTab, required this.tabs});
  final int tab;
  final ValueChanged<int> onTab;
  final List<(String, IconData, IconData, Widget)> tabs;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone, text = Theme.of(context).textTheme;
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onTab(0);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: IndexedStack(index: tab, sizing: StackFit.expand, children: [for (final (_, _, _, page) in tabs) page]),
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
                for (final (i, (label, icon, active, _)) in tabs.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == tab,
                      child: InkResponse(
                        radius: 48,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onTab(i);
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
                                  color: i == tab ? Brand.yellow : Brand.yellow.withValues(alpha: 0),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(i == tab ? active : icon, size: 25, color: i == tab ? Brand.ink : tone.soft),
                              ),
                              Text(
                                label,
                                style: text.bodySmall?.copyWith(
                                  fontWeight: i == tab ? FontWeight.w700 : FontWeight.w500,
                                  color: i == tab ? tone.text : tone.soft,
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
