import 'package:flutter/foundation.dart';

import '../auth/auth_failure.dart';
import '../services/app_services.dart';

/// Стан форм автентифікації: виконання запиту та його помилка.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._services);

  final AppServices _services;

  bool _loading = false;
  String? _error;
  bool _needsRelogin = false;
  String? _resetSentTo;
  bool _disposed = false;

  bool get loading => _loading;
  String? get error => _error;
  bool get needsRelogin => _needsRelogin;

  /// Адреса, на яку надіслано лист відновлення пароля.
  String? get resetSentTo => _resetSentTo;

  /// Прибирає повідомлення попередньої спроби.
  void clear() {
    _error = null;
    _needsRelogin = false;
    _resetSentTo = null;
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) => _run(
    () async {
      await _services.auth.signIn(email: email, password: password);
      await _services.analytics.logLogin();
    },
    reason: 'Помилка входу',
    fallback: 'Не вдалося увійти. Спробуйте пізніше.',
  );

  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
  }) => _run(
    () async {
      await _services.auth.signUp(
        email: email,
        password: password,
        displayName: displayName,
      );
      await _services.analytics.logSignUp();
    },
    reason: 'Помилка реєстрації',
    fallback: 'Не вдалося зареєструватися. Спробуйте пізніше.',
  );

  Future<bool> sendPasswordReset(String email) => _run(
    () async {
      await _services.auth.sendPasswordResetEmail(email: email);
      await _services.analytics.logEvent('password_reset_requested');
      _resetSentTo = email;
    },
    reason: 'Помилка відновлення пароля',
    fallback: 'Не вдалося надіслати лист. Спробуйте пізніше.',
  );

  Future<bool> changePassword(String current, String next) => _run(
    () async {
      await _services.auth.changePassword(
        currentPassword: current,
        newPassword: next,
      );
      await _services.analytics.logEvent('password_changed');
    },
    reason: 'Помилка зміни пароля',
    fallback: 'Не вдалося змінити пароль. Спробуйте пізніше.',
  );

  Future<void> signOut() => _services.auth.signOut();

  Future<bool> _run(
    Future<void> Function() action, {
    required String reason,
    required String fallback,
  }) async {
    if (_loading) return false;
    _loading = true;
    clear();
    try {
      await action();
      return true;
    } on AuthFailure catch (e) {
      _error = e.message;
      _needsRelogin = e.requiresRecentLogin;
    } catch (e, stackTrace) {
      await _services.errors.recordError(e, stackTrace, reason: reason);
      _error = fallback;
    } finally {
      _loading = false;
      notifyListeners();
    }
    return false;
  }

  @override
  void notifyListeners() {
    // Екран може закритися раніше, ніж завершиться запит.
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
