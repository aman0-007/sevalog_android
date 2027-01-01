import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'models.dart';

/// A safe place for small texts. Tests use one in memory.
abstract interface class Vault {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> clear();
}

/// Encrypted with a key that stays in the phone's keystore (Android) or keychain (iPhone).
class PhoneVault implements Vault {
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);
  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);
  @override
  Future<void> clear() => _storage.deleteAll();
}

/// Who is signed in, and the last dashboard for places with bad reception.
class SessionStore extends ValueNotifier<Session?> {
  SessionStore(this._vault) : super(null);

  final Vault _vault;
  static const _session = 'session', _dashboard = 'dashboard';

  Future<void> load() async {
    try {
      final text = await _vault.read(_session);
      if (text != null) value = Session.fromJson(jsonDecode(text) as Json);
    } catch (_) {
      // The key was lost, for example after moving to another phone: sign in again
      await _forget();
    }
  }

  Future<void> save(Session session) async {
    value = session;
    await _quietly(() => _vault.write(_session, jsonEncode(session.toJson())));
  }

  Future<void> signOut() async {
    value = null;
    await _forget();
  }

  Future<void> saveDashboard(Json data, {required String token}) async {
    // Somebody may have signed out while it was loading
    if (value?.token == token) await _quietly(() => _vault.write(_dashboard, jsonEncode(data)));
  }

  Future<Json?> savedDashboard() async {
    try {
      final text = await _vault.read(_dashboard);
      return text == null ? null : jsonDecode(text) as Json;
    } catch (_) {
      return null;
    }
  }

  Future<void> _forget() => _quietly(_vault.clear);

  /// A full or broken storage must not stop the app.
  Future<void> _quietly(Future<void> Function() work) async {
    try {
      await work();
    } catch (error) {
      debugPrint('Storage: $error');
    }
  }
}
