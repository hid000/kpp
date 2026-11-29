import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/company.dart';
import '../../core/state/job_store.dart';
import '../../core/widgets/widgets.dart';

/// Питає підтвердження й переміщує компанію до Кошика.
Future<bool> confirmMoveCompanyToTrash(
  BuildContext context,
  Company company,
) async {
  final JobStore store = context.read<JobStore>();
  final bool confirmed = await showConfirmDialog(
    context,
    title: 'Видалити компанію?',
    message:
        'Компанію «${company.name}» буде переміщено до Кошика. Її вакансії '
        'залишаться, а компанію можна відновити.',
    confirmText: 'У Кошик',
    destructive: true,
  );
  if (confirmed) await store.moveCompanyToTrash(company.id);
  return confirmed;
}
