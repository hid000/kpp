import 'dart:async';

import 'package:flutter/foundation.dart';

import '../auth/app_user.dart';
import '../auth/auth_failure.dart';
import '../data/data_failure.dart';
import '../data/repositories.dart';
import '../files/file_storage.dart';
import '../files/picked_file.dart';
import '../models/user_profile.dart';
import '../services/app_services.dart';

/// Завантаження та редагування даних профілю.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._services, this._profiles)
    : _user = _services.auth.currentUser {
    _subscription = _services.auth.userChanges().listen((user) {
      _user = user;
      notifyListeners();
    });
  }

  final AppServices _services;
  final UserProfileRepository _profiles;
  late final StreamSubscription<AppUser?> _subscription;

  AppUser? _user;
  bool _saving = false;
  String? _error;
  bool _disposed = false;

  AppUser? get user => _user;
  bool get saving => _saving;
  String? get error => _error;

  /// Бажана посада з документа `users/{uid}`; `null`, якщо його ще немає
  /// або прочитати не вдалося.
  Future<String?> loadDesiredPosition() async {
    try {
      return (await _profiles.getProfile())?.desiredPosition;
    } catch (e, stackTrace) {
      await _services.errors.recordError(e, stackTrace, reason: 'Профіль');
      _error = e is DataFailure ? e.message : 'Не вдалося прочитати профіль.';
      notifyListeners();
      return null;
    }
  }

  /// Ім'я зберігається в Firebase Auth, решта даних — у Firestore.
  Future<bool> updateProfile({
    required String firstName,
    required String lastName,
    required String desiredPosition,
  }) => _update(() async {
    await _services.auth.updateProfile(
      displayName: '${firstName.trim()} ${lastName.trim()}'.trim(),
    );
    await _saveDocument(desiredPosition.trim());
  }, event: 'profile_updated');

  Future<bool> updatePhoto(String url) => _update(() async {
    await _services.auth.updateProfile(photoUrl: url);
    await _saveDocument(null);
  }, event: 'photo_changed');

  /// Вантажить зображення з пристрою у хмарне сховище й робить його фото
  /// профілю. Повертає false, якщо вибір скасовано або сталася помилка.
  Future<bool> uploadPhoto() async {
    if (_saving) return false;
    PickedFile? file;
    try {
      file = await _services.pickFile(FileRules.images);
    } catch (e, stackTrace) {
      await _services.errors.recordError(e, stackTrace, reason: 'Вибір фото');
    }
    if (file == null) return false;
    final PickedFile picked = file;
    return _update(() async {
      FileRules.check(picked, FileRules.images);
      final StoredFile stored = await _services.files.upload(
        path:
            'users/${_services.auth.currentUser!.uid}/avatar/'
            '${DateTime.now().microsecondsSinceEpoch}.${picked.extension}',
        bytes: picked.bytes,
        contentType: picked.contentType,
      );
      await _services.auth.updateProfile(photoUrl: stored.url);
      await _saveDocument(null);
    }, event: 'photo_uploaded');
  }

  /// [desiredPosition] == null — залишити збережену посаду.
  Future<void> _saveDocument(String? desiredPosition) async {
    final String position =
        desiredPosition ??
        (await _profiles.getProfile())?.desiredPosition ??
        '';
    final AppUser user = _services.auth.currentUser!;
    await _profiles.saveProfile(
      UserProfile(
        displayName: user.name,
        email: user.email,
        desiredPosition: position,
        photoUrl: user.photoUrl ?? '',
      ),
    );
  }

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
    } on DataFailure catch (e) {
      _error = e.message;
    } on StorageFailure catch (e) {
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
