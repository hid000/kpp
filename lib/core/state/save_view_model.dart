import 'package:flutter/foundation.dart';

import 'job_store.dart';

enum SaveStatus { idle, saving, success, failure }

/// Спільна логіка форм створення та редагування: стан збереження, помилка і
/// захист від повторного надсилання.
abstract class SaveViewModel extends ChangeNotifier {
  SaveViewModel(this.store);

  @protected
  final JobStore store;

  SaveStatus _status = SaveStatus.idle;
  String? _error;
  bool _disposed = false;

  SaveStatus get status => _status;
  bool get saving => _status == SaveStatus.saving;
  String? get error => _error;

  @protected
  Future<bool> run(Future<bool> Function() operation) async {
    if (saving) return false;
    _status = SaveStatus.saving;
    _error = null;
    notifyListeners();
    final bool ok = await operation();
    _status = ok ? SaveStatus.success : SaveStatus.failure;
    _error = ok ? null : store.actionError;
    notifyListeners();
    return ok;
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
