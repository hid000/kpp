import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/interview.dart';
import '../../core/state/job_store.dart';
import '../../core/widgets/widgets.dart';

/// Питає підтвердження й видаляє співбесіду.
Future<bool> confirmDeleteInterview(
  BuildContext context,
  Interview interview,
) async {
  final JobStore store = context.read<JobStore>();
  final bool confirmed = await showConfirmDialog(
    context,
    title: 'Видалити співбесіду?',
    message:
        '«${interview.title}» (${interview.company}) буде видалено назавжди.',
    confirmText: 'Видалити',
    destructive: true,
  );
  if (confirmed) await store.deleteInterview(interview.id);
  return confirmed;
}
