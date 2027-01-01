import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/api.dart';
import '../theme.dart';
import 'common.dart';

/// A form whose fields have the names of the server, so that its complaints land at the right field.
mixin ServerForm<W extends StatefulWidget> on State<W> {
  final _text = <String, TextEditingController>{};
  final errors = <String, String>{};
  final scroll = ScrollController();
  bool busy = false;
  String? problem;

  TextEditingController text(String key, [String start = '']) => _text[key] ??= TextEditingController(text: start);
  String value(String key) => _text[key]?.text.trim() ?? '';

  /// Null instead of an empty text, which clears the field on the server.
  String? optional(String key) => value(key).isEmpty ? null : value(key);

  @override
  void dispose() {
    for (final controller in _text.values) {
      controller.dispose();
    }
    scroll.dispose();
    super.dispose();
  }

  void clearError(String key) {
    if (errors.containsKey(key)) setState(() => errors.remove(key));
  }

  Widget field(
    String key,
    String label, {
    String? hint,
    String? help,
    TextInputType? keyboard,
    TextCapitalization capitals = TextCapitalization.sentences,
    bool secret = false,
    bool last = false,
    int lines = 1,
    int maxLength = 200,
    Iterable<String>? autofill,
    List<TextInputFormatter>? formatters,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: AppField(
      label: label,
      controller: text(key),
      hint: hint,
      help: help,
      error: errors[key],
      keyboard: keyboard,
      capitals: secret || keyboard == TextInputType.emailAddress ? TextCapitalization.none : capitals,
      secret: secret,
      last: last,
      lines: lines,
      maxLength: maxLength,
      autofill: autofill,
      formatters: formatters,
      onChanged: (_) => clearError(key),
    ),
  );

  Widget? get problemNotice =>
      problem == null ? null : Padding(padding: const EdgeInsets.only(bottom: 18), child: Notice(problem!, isError: true));

  /// Checks the form, sends it and gives back whether that worked.
  Future<bool> submit(Map<String, String?> checks, Future<void> Function() send) async {
    FocusScope.of(context).unfocus();
    setState(() {
      problem = null;
      errors
        ..clear()
        ..addAll({for (final MapEntry(:key, :value) in checks.entries) key: ?value});
    });
    if (errors.isNotEmpty) {
      HapticFeedback.heavyImpact().ignore();
      _complain('Please look at the marked fields.');
      return false;
    }
    setState(() => busy = true);
    try {
      await send();
      return true;
    } on ApiException catch (error) {
      if (mounted) {
        errors.addAll(error.fields);
        _complain(error.message);
      }
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _complain(String message) {
    setState(() => problem = message);
    if (scroll.hasClients) scroll.jumpTo(0);
  }
}

/// A field that opens something to choose from, such as a calendar.
class PickerField extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.hint = 'Choose',
    this.icon = Icons.calendar_today_rounded,
    this.error,
    this.help,
    this.onClear,
  });

  final String label, hint;
  final String? value, error, help;
  final IconData icon;
  final VoidCallback onTap;

  /// Shows a cross that empties the field.
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone, text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.titleMedium),
        const SizedBox(height: 7),
        Material(
          color: tone.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: error == null ? BorderSide.none : BorderSide(color: tone.error, width: 1.6),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(value ?? hint, style: text.bodyLarge?.copyWith(color: value == null ? tone.soft : null)),
                  ),
                ),
                if (value != null && onClear != null)
                  IconButton(
                    tooltip: 'Clear',
                    onPressed: onClear,
                    icon: Icon(Icons.close_rounded, size: 20, color: tone.soft),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Icon(icon, size: 20, color: tone.soft),
                  ),
              ],
            ),
          ),
        ),
        if (error ?? help case final note?)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(note, style: text.bodySmall?.copyWith(color: error == null ? null : tone.error)),
          ),
      ],
    );
  }
}
