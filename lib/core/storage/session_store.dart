import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:school_erp_app/core/session/session.dart';

/// Where the signed-in session is kept between app launches.
abstract class SessionStore {
  Future<Session?> read();
  Future<void> write(Session session);
  Future<void> clear();
}

/// Production store: the device's encrypted storage (Keychain / Keystore).
class SecureSessionStore implements SessionStore {
  SecureSessionStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _accessKey = 'educript_access_token';
  static const _refreshKey = 'educript_refresh_token';

  final FlutterSecureStorage _storage;

  @override
  Future<Session?> read() async {
    final access = await _storage.read(key: _accessKey);
    final refresh = await _storage.read(key: _refreshKey);
    if (access == null || refresh == null) return null;
    return Session(accessToken: access, refreshToken: refresh);
  }

  @override
  Future<void> write(Session session) async {
    await _storage.write(key: _accessKey, value: session.accessToken);
    await _storage.write(key: _refreshKey, value: session.refreshToken);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}

/// For tests: keeps the session in memory only.
class MemorySessionStore implements SessionStore {
  Session? _session;

  @override
  Future<Session?> read() async => _session;

  @override
  Future<void> write(Session session) async => _session = session;

  @override
  Future<void> clear() async => _session = null;
}
