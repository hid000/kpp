import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/vacancy.dart';
import '../../core/state/job_store.dart';
import '../../core/widgets/widgets.dart';

/// Питає підтвердження й переміщує вакансію до Кошика.
Future<bool> confirmMoveVacancyToTrash(
  BuildContext context,
  Vacancy vacancy,
) async {
  final JobStore store = context.read<JobStore>();
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final bool confirmed = await showConfirmDialog(
    context,
    title: 'Видалити вакансію?',
    message:
        'Вакансію «${vacancy.title}» (${vacancy.company}) буде переміщено '
        'до Кошика разом зі співбесідами. Її можна відновити.',
    confirmText: 'У Кошик',
    destructive: true,
  );
  if (!confirmed) return false;
  await store.moveVacancyToTrash(vacancy.id);
  messenger.showSnackBar(
    const SnackBar(
      content: Text('Вакансію переміщено до Кошика'),
      behavior: SnackBarBehavior.floating,
    ),
  );
  return true;
}
