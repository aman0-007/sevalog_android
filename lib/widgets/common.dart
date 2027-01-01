import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

enum ButtonKind { main, accent, quiet }

/// The one button of the app. It gives a little when pressed.
class AppButton extends StatefulWidget {
  const AppButton(this.label, {super.key, required this.onTap, this.kind = ButtonKind.main, this.busy = false, this.icon});

  final String label;
  final VoidCallback? onTap;
  final ButtonKind kind;
  final bool busy;
  final IconData? icon;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  final _states = WidgetStatesController();

  @override
  void initState() {
    super.initState();
    _states.addListener(() {
      // The button changes these while it is being built, too
      WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? setState(() {}) : null);
    });
  }

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tone = context.tone;
    final (back, front) = switch (widget.kind) {
      ButtonKind.main => (tone.button, tone.onButton),
      ButtonKind.accent => (Brand.yellow, Brand.ink),
      ButtonKind.quiet => (Colors.transparent, tone.text),
    };
    final pressed = _states.value.contains(WidgetState.pressed);
    return AnimatedScale(
      scale: pressed && !isCalm(context) ? .97 : 1,
      duration: const Duration(milliseconds: 110),
      child: Semantics(
        label: widget.busy ? '${widget.label}, please wait' : null,
        child: TextButton(
          statesController: _states,
          onPressed: widget.busy || widget.onTap == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  widget.onTap!();
                },
          style: TextButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            backgroundColor: back,
            foregroundColor: front,
            disabledBackgroundColor: widget.busy ? back : tone.card,
            disabledForegroundColor: widget.busy ? front : tone.soft,
            textStyle: Theme.of(context).textTheme.labelLarge,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: widget.kind == ButtonKind.quiet ? BorderSide(color: tone.line, width: 1.5) : BorderSide.none,
            ),
          ),
          child: widget.busy
              ? SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.6, color: front))
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    if (widget.icon != null) Icon(widget.icon, size: 21),
                    Flexible(child: Text(widget.label, textAlign: TextAlign.center)),
                  ],
                ),
        ),
      ),
    );
  }
}

/// A text field with its name above it and its problem below it.
class AppField extends StatefulWidget {
  const AppField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.help,
    this.error,
    this.focusNode,
    this.keyboard,
    this.capitals = TextCapitalization.none,
    this.autofill,
    this.secret = false,
    this.onSecretShown,
    this.onChanged,
    this.onDone,
    this.last = false,
    this.lines = 1,
    this.maxLength,
    this.formatters,
  });

  final String label;
  final TextEditingController controller;
  final String? hint, help, error;
  final FocusNode? focusNode;
  final TextInputType? keyboard;
  final TextCapitalization capitals;
  final Iterable<String>? autofill;

  /// A password. An eye button shows it.
  final bool secret;
  final ValueChanged<bool>? onSecretShown;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onDone;

  /// The keyboard shows "done" instead of "next".
  final bool last;
  final int lines;
  final int? maxLength;
  final List<TextInputFormatter>? formatters;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  bool _shown = false;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone, text = Theme.of(context).textTheme;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color, width: width),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Text(widget.label, style: text.titleMedium)),
        const SizedBox(height: 7),
        Semantics(
          label: widget.label,
          child: TextField(
            controller: widget.controller,
            focusNode: widget.focusNode,
            keyboardType: widget.lines > 1 ? TextInputType.multiline : widget.keyboard,
            textCapitalization: widget.capitals,
            autofillHints: widget.autofill,
            obscureText: widget.secret && !_shown,
            autocorrect: !widget.secret && widget.keyboard != TextInputType.emailAddress,
            enableSuggestions: !widget.secret,
            textInputAction: widget.lines > 1 ? null : (widget.last ? TextInputAction.done : TextInputAction.next),
            onChanged: widget.onChanged,
            onSubmitted: widget.onDone == null ? null : (_) => widget.onDone!(),
            minLines: widget.lines,
            maxLines: widget.lines,
            inputFormatters: [if (widget.maxLength != null) LengthLimitingTextInputFormatter(widget.maxLength), ...?widget.formatters],
            style: text.bodyLarge,
            decoration: InputDecoration(
              hintText: widget.hint,
              hintStyle: text.bodyLarge?.copyWith(color: tone.soft.withValues(alpha: .7)),
              filled: true,
              fillColor: tone.card,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
              enabledBorder: border(widget.error == null ? tone.card : tone.error, 1.6),
              focusedBorder: border(widget.error == null ? tone.text : tone.error, 1.8),
              suffixIcon: widget.secret
                  ? IconButton(
                      tooltip: _shown ? 'Hide password' : 'Show password',
                      icon: Icon(_shown ? Icons.visibility_off_rounded : Icons.visibility_rounded, color: tone.soft),
                      onPressed: () {
                        setState(() => _shown = !_shown);
                        widget.onSecretShown?.call(_shown);
                      },
                    )
                  : null,
            ),
          ),
        ),
        if (widget.error ?? widget.help case final note?)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Semantics(
              liveRegion: widget.error != null,
              child: Text(note, style: text.bodySmall?.copyWith(color: widget.error == null ? null : tone.error)),
            ),
          ),
      ],
    );
  }
}

/// Words to choose from, one or several.
class Choices extends StatelessWidget {
  const Choices({
    super.key,
    required this.label,
    required this.options,
    required this.chosen,
    required this.onTap,
    this.error,
    this.several = false,
  });

  final String label;
  final List<String> options;
  final Set<String> chosen;
  final ValueChanged<String> onTap;
  final String? error;
  final bool several;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone, text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.titleMedium),
        const SizedBox(height: 9),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in options)
              Builder(
                builder: (context) {
                  final on = chosen.contains(option);
                  return Semantics(
                    button: true,
                    selected: on,
                    inMutuallyExclusiveGroup: !several,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onTap(option);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        constraints: const BoxConstraints(minHeight: 48, minWidth: 56),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(color: on ? Brand.yellow : tone.card, borderRadius: BorderRadius.circular(14)),
                        child: Text(
                          option,
                          textAlign: TextAlign.center,
                          style: text.titleMedium?.copyWith(color: on ? Brand.ink : tone.text),
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: Semantics(
              liveRegion: true,
              child: Text(error!, style: text.bodySmall?.copyWith(color: tone.error)),
            ),
          ),
      ],
    );
  }
}

/// A short message between other things on a page.
class Notice extends StatelessWidget {
  const Notice(this.message, {super.key, this.isError = false, this.action, this.icon});

  final String message;
  final bool isError;
  final Widget? action;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: isError ? tone.error.withValues(alpha: .1) : tone.card, borderRadius: BorderRadius.circular(16)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Icon(
              icon ?? (isError ? Icons.error_outline_rounded : Icons.info_outline_rounded),
              size: 22,
              color: isError ? tone.error : tone.text,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(message, style: Theme.of(context).textTheme.bodyMedium),
                  ?action,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A word that can be tapped, large enough for a finger.
class TextLink extends StatelessWidget {
  const TextLink(this.label, {super.key, required this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: context.tone.text,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 2),
      textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(decoration: TextDecoration.underline, decorationThickness: 1.6),
    ),
    child: Text(label),
  );
}

/// A round button with a back arrow at the top of a page.
class BackArrow extends StatelessWidget {
  const BackArrow({super.key, this.onTap});
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Back',
    onPressed: onTap ?? () => Navigator.maybePop(context),
    style: IconButton.styleFrom(backgroundColor: context.tone.card, minimumSize: const Size.square(48)),
    icon: Icon(Icons.arrow_back_rounded, color: context.tone.text),
  );
}

/// A page with content that scrolls and keeps clear of the keyboard. Wide screens get a narrow column.
class FormPage extends StatelessWidget {
  const FormPage({super.key, this.header, required this.children, this.footer, this.scroll});

  final Widget? header;
  final List<Widget> children;

  /// Stays visible at the bottom, above the keyboard.
  final Widget? footer;
  final ScrollController? scroll;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              if (header != null) Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 6), child: header),
              Expanded(
                child: SingleChildScrollView(
                  controller: scroll,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
                ),
              ),
              if (footer != null) Padding(padding: const EdgeInsets.fromLTRB(24, 8, 24, 16), child: footer),
            ],
          ),
        ),
      ),
    ),
  );
}
