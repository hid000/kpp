/// Помилка роботи з даними з повідомленням, зрозумілим користувачеві.
class DataFailure implements Exception {
  const DataFailure(this.code, this.message);

  final String code;
  final String message;

  /// Перетворює код помилки Cloud Firestore на повідомлення українською.
  factory DataFailure.fromCode(String code) {
    final String message = switch (code) {
      'permission-denied' =>
        'Немає доступу до даних. Перевірте правила Firestore.',
      'unauthenticated' =>
        'Увійдіть в обліковий запис, щоб працювати з даними.',
      'unavailable' || 'deadline-exceeded' =>
        'Немає з’єднання з сервером. Перевірте інтернет і повторіть.',
      'not-found' => 'Запис або базу даних Firestore не знайдено.',
      'resource-exhausted' => 'Вичерпано ліміт запитів. Спробуйте пізніше.',
      _ => 'Не вдалося виконати операцію з даними. Спробуйте ще раз.',
    };
    return DataFailure(code, message);
  }

  @override
  String toString() => 'DataFailure($code): $message';
}
