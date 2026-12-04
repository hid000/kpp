import 'package:flutter/foundation.dart';

import '../data/data_failure.dart';
import '../data/repositories.dart';
import '../files/file_storage.dart';
import '../files/picked_file.dart';
import '../models/attachment.dart';
import '../services/app_services.dart';
import 'job_store.dart';

/// Файли однієї вакансії: завантаження у хмарне сховище та збереження їхніх
/// метаданих у Firestore.
class AttachmentsViewModel extends ChangeNotifier {
  AttachmentsViewModel({
    required this.repository,
    required this.services,
    required this.vacancyId,
  });

  final AttachmentRepository repository;
  final AppServices services;
  final String vacancyId;

  List<Attachment> _items = [];
  LoadStatus _status = LoadStatus.loading;
  bool _busy = false;
  String? _error;
  bool _disposed = false;

  List<Attachment> get items => List.unmodifiable(_items);
  LoadStatus get status => _status;

  /// Триває завантаження або видалення файлу.
  bool get busy => _busy;
  String? get error => _error;

  Future<void> load() async {
    _status = LoadStatus.loading;
    _error = null;
    notifyListeners();
    try {
      _items = await repository.getAttachments(vacancyId)
        ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
      _status = LoadStatus.ready;
    } catch (e, stackTrace) {
      _status = LoadStatus.failed;
      await _report(e, stackTrace, 'Список файлів');
    }
    notifyListeners();
  }

  /// Вибирає файл на пристрої, вантажить його у сховище й записує метадані.
  Future<bool> pickAndUpload() => _run('Завантаження файлу', () async {
    final PickedFile? file = await services.pickFile(FileRules.documents);
    if (file == null) return false;
    FileRules.check(file, FileRules.documents);
    final String? uid = services.auth.currentUser?.uid;
    if (uid == null) throw DataFailure.fromCode('unauthenticated');
    final String id = 'a-${DateTime.now().microsecondsSinceEpoch}';
    // У шляху лише латиниця: оригінальна назва зберігається в Firestore.
    final StoredFile stored = await services.files.upload(
      path: 'users/$uid/vacancies/$vacancyId/$id.${file.extension}',
      bytes: file.bytes,
      contentType: file.contentType,
    );
    final Attachment attachment = Attachment(
      id: id,
      name: file.name,
      url: stored.url,
      path: stored.path,
      size: file.bytes.length,
      contentType: file.contentType,
      uploadedAt: DateTime.now(),
    );
    try {
      await repository.saveAttachment(vacancyId, attachment);
    } catch (_) {
      // Без запису в базі файл став би «сиротою» у сховищі.
      await services.files.delete(stored.path);
      rethrow;
    }
    _items = [attachment, ..._items];
    await services.analytics.logEvent('file_uploaded');
    return true;
  });

  Future<bool> remove(Attachment attachment) =>
      _run('Видалення файлу', () async {
        await services.files.delete(attachment.path);
        await repository.deleteAttachment(vacancyId, attachment.id);
        _items = [
          for (final a in _items)
            if (a.id != attachment.id) a,
        ];
        return true;
      });

  Future<bool> _run(String reason, Future<bool> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      return await action();
    } catch (e, stackTrace) {
      await _report(e, stackTrace, reason);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> _report(Object e, StackTrace stackTrace, String reason) async {
    _error = switch (e) {
      StorageFailure(:final message) => message,
      DataFailure(:final message) => message,
      _ => 'Не вдалося виконати операцію з файлом.',
    };
    await services.errors.recordError(e, stackTrace, reason: reason);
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
