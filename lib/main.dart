import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/api.dart';
import 'data/session_store.dart';
import 'settings.dart';

/// The address of the server. For one on your own computer: --dart-define=API_URL=http://10.0.2.2:5000/api
const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'https://sai9.tech/api');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = Settings(await SharedPreferences.getInstance());
  final sessions = SessionStore(PhoneVault());
  await sessions.load();
  registerFontLicence();
  runApp(HumblooApp(api: Api(apiUrl, sessions), settings: settings));
}
