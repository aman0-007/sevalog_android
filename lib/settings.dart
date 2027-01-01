import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Small choices that stay on the phone.
class Settings extends ChangeNotifier {
  Settings(this._prefs);
  final SharedPreferences _prefs;

  bool get introSeen => _prefs.getBool('introSeen') ?? false;
  Future<void> finishIntro() => _change(() => _prefs.setBool('introSeen', true));

  ThemeMode get theme => ThemeMode.values.asNameMap()[_prefs.getString('theme')] ?? ThemeMode.system;
  Future<void> setTheme(ThemeMode mode) => _change(() => _prefs.setString('theme', mode.name));

  /// Whether the organiser's phone listens while it shows the QR code.
  bool get listens => _prefs.getBool('listens') ?? false;
  Future<void> setListens(bool on) => _change(() => _prefs.setBool('listens', on));

  Future<void> _change(Future<bool> Function() write) async {
    await write();
    notifyListeners();
  }
}
