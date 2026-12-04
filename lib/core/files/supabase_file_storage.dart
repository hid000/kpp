import 'dart:typed_data';

import 'package:supabase/supabase.dart';

import 'file_storage.dart';

/// Supabase Storage: публічний bucket, доступ обмежують Storage Policies
/// (`supabase/policies.sql`).
class SupabaseFileStorage implements FileStorage {
  SupabaseFileStorage(SupabaseClient client, {this.bucket = defaultBucket})
    : _storage = client.storage;

  static const String defaultBucket = 'job-files';

  static const String _url = String.fromEnvironment('SUPABASE_URL');
  static const String _key = String.fromEnvironment('SUPABASE_ANON_KEY');

  final SupabaseStorageClient _storage;
  final String bucket;

  /// Сховище з ключами з `--dart-define`, або вимкнене, якщо їх немає.
  static FileStorage fromEnvironment() => _url.isEmpty || _key.isEmpty
      ? const DisabledFileStorage()
      : SupabaseFileStorage(SupabaseClient(_url, _key));

  @override
  Future<StoredFile> upload({
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    try {
      await _storage
          .from(bucket)
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: contentType),
          );
      return StoredFile(
        path: path,
        url: _storage.from(bucket).getPublicUrl(path),
      );
    } on StorageException catch (e) {
      throw _failure(e);
    }
  }

  @override
  Future<void> delete(String path) async {
    try {
      await _storage.from(bucket).remove([path]);
    } on StorageException catch (e) {
      throw _failure(e);
    }
  }

  StorageFailure _failure(StorageException e) => StorageFailure(
    switch (e.statusCode) {
      '401' || '403' => 'Сховище відхилило запит. Перевірте Storage Policies.',
      '404' => 'Bucket «$bucket» не знайдено.',
      '413' => 'Файл завеликий для сховища.',
      _ => 'Помилка файлового сховища: ${e.message}',
    },
  );
}
