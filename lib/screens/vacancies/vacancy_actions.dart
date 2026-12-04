import 'package:flutter/material.dart';

import '../../core/models/vacancy.dart';
import '../../core/widgets/widgets.dart';

/// Питає підтвердження й переміщує вакансію до Кошика.
Future<bool> confirmMoveVacancyToTrash(
  BuildContext context,
  Vacancy vacancy,
) async {
  final bool confirmed = await showConfirmDialog(
    context,
    title: 'Видалити вакансію?',
    message:
        'Вакансію «${vacancy.title}» (${vacancy.company}) буде переміщено '
        'до Кошика разом зі співбесідами. Її можна відновити.',
    confirmText: 'У Кошик',
    destructive: true,
  );
  if (!confirmed || !context.mounted) return false;
  return runStoreAction(
    context,
    (store) => store.moveVacancyToTrash(vacancy.id),
    success: 'Вакансію переміщено до Кошика',
  );
}
