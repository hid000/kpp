import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'file_storage.dart';

/// Файл, вибраний користувачем на пристрої.
class PickedFile {
  const PickedFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;

  String get extension =>
      name.contains('.') ? name.split('.').last.toLowerCase() : '';

  String get contentType => switch (extension) {
    'pdf' => 'application/pdf',
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    'doc' => 'application/msword',
    'docx' =>
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    _ => 'application/octet-stream',
  };
}

/// Правила вибору файлів.
abstract final class FileRules {
  static const List<String> documents = [
    'pdf',
    'doc',
    'docx',
    'png',
    'jpg',
    'jpeg',
  ];
  static const List<String> images = ['png', 'jpg', 'jpeg'];
  static const int maxBytes = 5 * 1024 * 1024;

  /// Кидає [StorageFailure], якщо файл не підходить.
  static void check(PickedFile file, List<String> allowed) {
    if (!allowed.contains(file.extension)) {
      throw StorageFailure('Дозволені файли: ${allowed.join(', ')}.');
    }
    if (file.bytes.isEmpty) throw const StorageFailure('Файл порожній.');
    if (file.bytes.length > maxBytes) {
      throw const StorageFailure('Файл більший за 5 МБ.');
    }
  }
}

/// Показує системний діалог вибору файлу; `null` — скасовано.
typedef FilePickerFunction =
    Future<PickedFile?> Function(List<String> extensions);

Future<PickedFile?> pickDeviceFile(List<String> extensions) async {
  final file = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: extensions,
  );
  if (file == null) return null;
  return PickedFile(name: file.name, bytes: await file.readAsBytes());
}
