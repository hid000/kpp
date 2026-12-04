import 'package:flutter/material.dart';

import '../../core/models/interview.dart';
import '../../core/widgets/widgets.dart';

/// Питає підтвердження й видаляє співбесіду.
Future<bool> confirmDeleteInterview(
  BuildContext context,
  Interview interview,
) async {
  final bool confirmed = await showConfirmDialog(
    context,
    title: 'Видалити співбесіду?',
    message:
        '«${interview.title}» (${interview.company}) буде видалено назавжди.',
    confirmText: 'Видалити',
    destructive: true,
  );
  if (!confirmed || !context.mounted) return false;
  return runStoreAction(context, (s) => s.deleteInterview(interview.id));
}
