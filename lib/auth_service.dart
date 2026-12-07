import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthUser {
  const AuthUser({required this.fullName, required this.email});

  final String fullName;
  final String email;
}

abstract interface class AuthService {
  Future<AuthUser> signIn({required String email, required String password});

  Future<AuthUser> register({
    required String fullName,
    required String email,
    required String password,
  });
}

class MockAuthService implements AuthService {
  const MockAuthService();

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    return AuthUser(fullName: _nameFromEmail(email), email: email.trim());
  }

  @override
  Future<AuthUser> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    return AuthUser(fullName: fullName.trim(), email: email.trim());
  }

  String _nameFromEmail(String email) {
    final localPart = email.trim().split('@').first;
    if (localPart.isEmpty) return 'Pengguna EquiLearn';
    final words = localPart.replaceAll(RegExp(r'[._-]+'), ' ').split(' ');
    return words
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }
}

class AuthController extends ChangeNotifier {
  static const _sessionKey = 'equilearn.auth.session.v1';
  static const _legacyEmailKey = 'equilearn.session.email';
  static const _legacyNameKey = 'equilearn.session.name';

  AuthController({
    required this.service,
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance {
    restoreSession();
  }

  final AuthService service;
  final Future<SharedPreferences> Function() _preferencesLoader;
  AuthUser? _currentUser;
  bool _isRestoring = true;
  bool _sessionRemembered = false;

  AuthUser? get currentUser => _currentUser;
  bool get isRestoring => _isRestoring;
  bool get sessionRemembered => _sessionRemembered;

  Future<void> restoreSession() async {
    try {
      final preferences = await _preferencesLoader();
      await preferences.reload();
      final stored = preferences.getString(_sessionKey);
      if (stored != null) {
        final data = jsonDecode(stored);
        if (data is Map<String, dynamic>) {
          final email = data['email'];
          final name = data['name'];
          if (email is String &&
              name is String &&
              email.isNotEmpty &&
              name.isNotEmpty) {
            _currentUser = AuthUser(fullName: name, email: email);
            _sessionRemembered = true;
          }
        }
      }
      // Migrate sessions written by the previous demo build.
      final email = preferences.getString(_legacyEmailKey);
      final name = preferences.getString(_legacyNameKey);
      if (email != null &&
          name != null &&
          email.isNotEmpty &&
          name.isNotEmpty &&
          _currentUser == null) {
        _currentUser = AuthUser(fullName: name, email: email);
        _sessionRemembered = await _writeSession(_currentUser!);
      }
    } catch (_) {
      // Sign in remains available if local storage is unavailable.
    } finally {
      _isRestoring = false;
      notifyListeners();
    }
  }

  Future<void> _saveSession(AuthUser user) async {
    _currentUser = user;
    _isRestoring = false;
    notifyListeners();
    try {
      _sessionRemembered = await _writeSession(user);
      if (!_sessionRemembered) {
        debugPrint('EquiLearn could not persist the local sign-in session.');
      }
    } catch (_) {
      // Keep the active session for this run even if persistence fails.
    }
  }

  Future<bool> _writeSession(AuthUser user) async {
    try {
      final preferences = await _preferencesLoader();
      final saved = await preferences.setString(
        _sessionKey,
        jsonEncode({'name': user.fullName, 'email': user.email}),
      );
      await preferences.remove(_legacyEmailKey);
      await preferences.remove(_legacyNameKey);
      return saved;
    } catch (_) {
      return false;
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    await _saveSession(await service.signIn(email: email, password: password));
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await _saveSession(
      await service.register(
        fullName: fullName,
        email: email,
        password: password,
      ),
    );
  }

  Future<void> signOut() async {
    _currentUser = null;
    _sessionRemembered = false;
    notifyListeners();
    try {
      final preferences = await _preferencesLoader();
      await preferences.remove(_sessionKey);
      await preferences.remove(_legacyEmailKey);
      await preferences.remove(_legacyNameKey);
    } catch (_) {}
  }
}
