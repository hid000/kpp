/// Файл, прикріплений до вакансії (резюме, супровідний лист, скриншот).
class Attachment {
  const Attachment({
    required this.id,
    required this.name,
    required this.url,
    required this.path,
    required this.size,
    required this.contentType,
    required this.uploadedAt,
  });

  final String id;

  /// Оригінальна назва файлу.
  final String name;

  /// Посилання для перегляду.
  final String url;

  /// Шлях у сховищі, потрібний для видалення.
  final String path;
  final int size;
  final String contentType;
  final DateTime uploadedAt;

  String get sizeLabel => size < 1024 * 1024
      ? '${(size / 1024).ceil()} КБ'
      : '${(size / 1024 / 1024).toStringAsFixed(1)} МБ';
}
