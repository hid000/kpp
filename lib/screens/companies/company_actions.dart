import 'package:flutter/material.dart';

import '../../core/models/company.dart';
import '../../core/widgets/widgets.dart';

/// Питає підтвердження й переміщує компанію до Кошика.
Future<bool> confirmMoveCompanyToTrash(
  BuildContext context,
  Company company,
) async {
  final bool confirmed = await showConfirmDialog(
    context,
    title: 'Видалити компанію?',
    message:
        'Компанію «${company.name}» буде переміщено до Кошика. Її вакансії '
        'залишаться, а компанію можна відновити.',
    confirmText: 'У Кошик',
    destructive: true,
  );
  if (!confirmed || !context.mounted) return false;
  return runStoreAction(context, (s) => s.moveCompanyToTrash(company.id));
}
