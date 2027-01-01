import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/api.dart';
import '../theme.dart';
import 'common.dart';

/// A list that loads itself: as a tab, or as a page of its own with a way back.
/// It loads again when it is pulled down, when something was changed on the server,
/// and when the app comes back after a while. A page that cannot be seen waits until it can.
class LoadPage<T> extends StatefulWidget {
  const LoadPage({
    super.key,
    required this.load,
    required this.builder,
    this.title,
    this.isTab = false,
    this.top = const [],
    this.question,
    this.action,
    this.footer,
  });

  final Future<T> Function() load;
  final List<Widget> Function(BuildContext context, T value) builder;
  final String? title;
  final bool isTab;

  /// Stays while the rest loads, for example a search field.
  final List<Widget> top;

  /// What was asked for, such as a filter. When it changes, the page loads again.
  final Object? question;

  /// A small button at the top right.
  final Widget? action;

  /// Stays at the bottom of a page.
  final Widget? Function(BuildContext context, T value)? footer;

  @override
  State<LoadPage<T>> createState() => _LoadPageState<T>();
}

class _LoadPageState<T> extends State<LoadPage<T>> with WidgetsBindingObserver {
  T? _value;
  String? _problem;
  Object? _answered;
  bool _stale = true;
  DateTime _loadedAt = DateTime(0);
  int _round = 0;
  late final _changes = Services.of(context).api.changes;
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _changes.addListener(_onChange);
    // So that "Check in now" appears on time
    _clock = Timer.periodic(const Duration(seconds: 30), (_) => mounted && _value != null ? setState(() {}) : null);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _changes.removeListener(_onChange);
    _clock.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && DateTime.now().difference(_loadedAt) > const Duration(minutes: 1)) _onChange();
  }

  @override
  void didUpdateWidget(LoadPage<T> old) {
    super.didUpdateWidget(old);
    if (old.question != widget.question) _onChange();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadIfSeen();
  }

  void _onChange() {
    _stale = true;
    _loadIfSeen();
  }

  void _loadIfSeen() {
    final seen = Visibility.of(context) && (ModalRoute.isCurrentOf(context) ?? true);
    if (_stale && seen) unawaited(_load());
  }

  Future<void> _load() async {
    _stale = false;
    final round = ++_round;
    final question = widget.question;
    try {
      final value = await widget.load();
      if (!mounted || round != _round) return;
      _loadedAt = DateTime.now();
      setState(() {
        _value = value;
        _answered = question;
        _problem = null;
      });
    } catch (error, trace) {
      if (error is! ApiException) debugPrint('$error\n$trace');
      if (mounted && round == _round) {
        setState(() => _problem = error is ApiException ? error.message : 'Something went wrong. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    final list = RefreshIndicator(
      onRefresh: _load,
      color: context.tone.onButton,
      backgroundColor: context.tone.button,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(20, widget.isTab ? 18 : 8, 20, 32),
        children: [
          if (widget.title != null || (widget.isTab && widget.action != null)) ...[
            Row(
              children: [
                Expanded(child: PageTitle(widget.title ?? '')),
                if (widget.isTab) ?widget.action,
              ],
            ),
            const SizedBox(height: 16),
          ],
          ...widget.top,
          if (_problem != null) ...[
            Notice(_problem!, isError: true, action: TextLink('Try again', onTap: () => unawaited(_load()))),
            const SizedBox(height: 14),
          ],
          if (value != null)
            // An older answer fades while the next one is on its way
            AnimatedOpacity(
              opacity: _answered == widget.question ? 1 : .45,
              duration: const Duration(milliseconds: 120),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.builder(context, value)),
            )
          else if (_problem == null) ...const [Blank(130), SizedBox(height: 12), Blank(90), SizedBox(height: 12), Blank(90)],
        ],
      ),
    );
    if (widget.isTab) return list;
    final footer = value == null ? null : widget.footer?.call(context, value);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const BackArrow(), ?widget.action]),
                ),
                Expanded(child: list),
                if (footer != null) Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 16), child: footer),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.headlineMedium));
}

/// The name of a part of a page, with more behind a link.
class Heading extends StatelessWidget {
  const Heading(this.title, {super.key, this.action, this.onTap, this.first = false});
  final String title;
  final String? action;
  final VoidCallback? onTap;

  /// Without the room above it.
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: first ? 0 : (action == null ? 28 : 16), bottom: action == null ? 12 : 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
        ),
        if (action != null) TextLink(action!, onTap: onTap),
      ],
    ),
  );
}

/// A grey shape while something loads.
class Blank extends StatelessWidget {
  const Blank(this.height, {super.key});
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Loading',
    child: Container(
      height: height,
      decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(24)),
    ),
  );
}

/// A row of a list: something at the left, a title, a few words, something at the right.
class CardRow extends StatelessWidget {
  const CardRow({super.key, required this.title, this.lines = const [], this.leading, this.trailing, this.below, this.onTap});

  final String title;
  final List<String?> lines;
  final Widget? leading, trailing, below;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: context.tone.card,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  spacing: 14,
                  children: [
                    ?leading,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(title, style: text.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                          for (final line in lines.nonNulls)
                            if (line.isNotEmpty) Text(line, style: text.bodySmall, maxLines: 3, overflow: TextOverflow.ellipsis),
                          if (below != null) Padding(padding: const EdgeInsets.only(top: 6), child: below),
                        ],
                      ),
                    ),
                    ?(trailing ?? (onTap == null ? null : Icon(Icons.chevron_right_rounded, color: context.tone.soft))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A short word on a small coloured field.
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.color});
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color ?? context.tone.page,
      borderRadius: BorderRadius.circular(9),
      border: color == null ? Border.all(color: context.tone.line) : null,
    ),
    child: Text(
      label,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600, color: color == null ? null : Brand.ink),
    ),
  );
}

/// Which part of a list is shown. One line that can be pushed to the side.
class Segments<K> extends StatelessWidget {
  const Segments({super.key, required this.options, required this.value, required this.onTap});
  final Map<K, String> options;
  final K value;
  final ValueChanged<K> onTap;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          spacing: 8,
          children: [
            for (final MapEntry(:key, value: label) in options.entries)
              Semantics(
                button: true,
                selected: key == value,
                inMutuallyExclusiveGroup: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onTap(key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    constraints: const BoxConstraints(minHeight: 48),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(color: key == value ? tone.button : tone.card, borderRadius: BorderRadius.circular(14)),
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(color: key == value ? tone.onButton : tone.text),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A search field that asks when the typing stops.
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.label, required this.onSearch});
  final String label;
  final ValueChanged<String> onSearch;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  Timer? _pause;

  @override
  void dispose() {
    _pause?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tone = context.tone, text = Theme.of(context).textTheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: tone.card),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        onChanged: (value) {
          _pause?.cancel();
          _pause = Timer(const Duration(milliseconds: 350), () => widget.onSearch(value.trim()));
        },
        textInputAction: TextInputAction.search,
        style: text.bodyLarge,
        decoration: InputDecoration(
          hintText: widget.label,
          hintStyle: text.bodyLarge?.copyWith(color: tone.soft),
          prefixIcon: Icon(Icons.search_rounded, color: tone.soft),
          filled: true,
          fillColor: tone.card,
          enabledBorder: border,
          focusedBorder: border.copyWith(borderSide: BorderSide(color: tone.text, width: 1.8)),
        ),
      ),
    );
  }
}

/// A round button at the top right of a page.
class RoundButton extends StatelessWidget {
  const RoundButton(this.icon, {super.key, required this.label, required this.onTap, this.bright = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool bright;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: label,
    onPressed: onTap,
    style: IconButton.styleFrom(backgroundColor: bright ? Brand.yellow : context.tone.card, minimumSize: const Size.square(48)),
    icon: Icon(icon, color: bright ? Brand.ink : context.tone.text),
  );
}

/// Shows a short message at the bottom.
void say(ScaffoldMessengerState messenger, String message, {bool isError = false}) {
  final tone = messenger.context.tone, text = Theme.of(messenger.context).textTheme;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? const Color(0xFFC4251A) : tone.button,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Text(message, style: text.bodyMedium?.copyWith(color: isError ? Colors.white : tone.onButton)),
      ),
    );
}

/// Does something on the server and says how it went. True when it worked.
Future<bool> act(BuildContext context, Future<void> Function() work, {String? done}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await work();
    if (done != null) say(messenger, done);
    return true;
  } on ApiException catch (error) {
    say(messenger, error.message, isError: true);
    return false;
  }
}

/// A question with two answers. True for [yes].
Future<bool> ask(BuildContext context, String title, String explanation, {required String yes, String no = 'Not now'}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.tone.page,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(title, style: Theme.of(context).textTheme.titleLarge),
        content: Text(explanation, style: Theme.of(context).textTheme.bodyMedium),
        actionsAlignment: MainAxisAlignment.end,
        actions: [
          TextLink(no, onTap: () => Navigator.pop(context, false)),
          TextLink(yes, onTap: () => Navigator.pop(context, true)),
        ],
      ),
    ) ??
    false;

/// A button that is busy while its work is done on the server.
class ActButton extends StatefulWidget {
  const ActButton(
    this.label, {
    super.key,
    required this.work,
    this.kind = ButtonKind.main,
    this.icon,
    this.done,
    this.question,
    this.explanation,
  });

  final String label;
  final Future<void> Function() work;
  final ButtonKind kind;
  final IconData? icon;

  /// Said when it worked.
  final String? done;

  /// Asked before anything happens.
  final String? question, explanation;

  @override
  State<ActButton> createState() => _ActButtonState();
}

class _ActButtonState extends State<ActButton> {
  bool _busy = false;

  Future<void> _run() async {
    final question = widget.question;
    if (question != null && !await ask(context, question, widget.explanation ?? '', yes: widget.label)) return;
    if (!mounted) return;
    setState(() => _busy = true);
    await act(context, widget.work, done: widget.done);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => AppButton(widget.label, kind: widget.kind, icon: widget.icon, busy: _busy, onTap: _run);
}

/// A panel from the bottom, clear of the keyboard.
Future<T?> openSheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: context.tone.page,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 5,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(color: context.tone.line, borderRadius: BorderRadius.circular(3)),
            ),
          ),
          child,
        ],
      ),
    ),
  ),
);
