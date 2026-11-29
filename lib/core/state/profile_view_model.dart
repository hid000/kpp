import 'dart:async';

import 'package:flutter/foundation.dart';

import '../auth/app_user.dart';
import '../auth/auth_failure.dart';
import '../services/app_services.dart';

/// Завантаження та редагування даних профілю.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._services) : _user = _services.auth.currentUser {
    _subscription = _services.auth.userChanges().listen((user) {
      _user = user;
      notifyListeners();
    });
  }

  final AppServices _services;
  late final StreamSubscription<AppUser?> _subscription;

  AppUser? _user;
  bool _saving = false;
  String? _error;
  bool _disposed = false;

  AppUser? get user => _user;
  bool get saving => _saving;
  String? get error => _error;

  Future<bool> updateName(String firstName, String lastName) => _update(
    () => _services.auth.updateProfile(
      displayName: '${firstName.trim()} ${lastName.trim()}'.trim(),
    ),
    event: 'profile_updated',
  );

  Future<bool> updatePhoto(String url) => _update(
    () => _services.auth.updateProfile(photoUrl: url),
    event: 'photo_changed',
  );

  Future<void> signOut() async {
    await _services.auth.signOut();
    await _services.analytics.logEvent('logout');
  }

  Future<bool> _update(
    Future<void> Function() action, {
    required String event,
  }) async {
    if (_saving) return false;
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      await action();
      _user = _services.auth.currentUser;
      await _services.analytics.logEvent(event);
      return true;
    } on AuthFailure catch (e) {
      _error = e.message;
    } catch (e, stackTrace) {
      await _services.errors.recordError(e, stackTrace, reason: event);
      _error = 'Не вдалося зберегти зміни.';
    } finally {
      _saving = false;
      notifyListeners();
    }
    return false;
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}
