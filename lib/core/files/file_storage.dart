import 'dart:typed_data';

/// Файл у хмарному сховищі.
class StoredFile {
  const StoredFile({required this.path, required this.url});

  final String path;
  final String url;
}

/// Помилка сховища з повідомленням для користувача.
class StorageFailure implements Exception {
  const StorageFailure(this.message);

  final String message;

  @override
  String toString() => 'StorageFailure: $message';
}

/// Хмарне файлове сховище. Застосунок не залежить від конкретного сервісу.
abstract interface class FileStorage {
  Future<StoredFile> upload({
    required String path,
    required Uint8List bytes,
    required String contentType,
  });

  Future<void> delete(String path);
}

/// Сховище без налаштованих ключів: пояснює, що треба зробити.
class DisabledFileStorage implements FileStorage {
  const DisabledFileStorage();

  static const StorageFailure _failure = StorageFailure(
    'Файлове сховище не налаштовано. Запустіть застосунок із SUPABASE_URL '
    'та SUPABASE_ANON_KEY.',
  );

  @override
  Future<StoredFile> upload({
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async => throw _failure;

  @override
  Future<void> delete(String path) async => throw _failure;
}

/// Сховище в пам'яті для тестів і демонстрації.
class MemoryFileStorage implements FileStorage {
  final Map<String, Uint8List> files = {};

  @override
  Future<StoredFile> upload({
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    files[path] = bytes;
    return StoredFile(path: path, url: 'https://files.example.com/$path');
  }

  @override
  Future<void> delete(String path) async => files.remove(path);
}
