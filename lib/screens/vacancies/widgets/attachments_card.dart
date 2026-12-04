import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/data/repositories.dart';
import '../../../core/models/attachment.dart';
import '../../../core/services/app_services.dart';
import '../../../core/state/attachments_view_model.dart';
import '../../../core/state/job_store.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/widgets.dart';

/// Файли вакансії: список, завантаження у хмарне сховище та видалення.
class AttachmentsCard extends StatelessWidget {
  const AttachmentsCard({super.key, required this.vacancyId});

  final String vacancyId;

  @override
  Widget build(BuildContext context) {
    final AppServices services = AppServices.of(context);
    return ChangeNotifierProvider(
      key: ValueKey(vacancyId),
      create: (context) => AttachmentsViewModel(
        repository: context.read<Repositories>().attachments,
        services: services,
        vacancyId: vacancyId,
      )..load(),
      child: Consumer<AttachmentsViewModel>(
        builder: (context, files, _) => SectionCard(
          title: 'Файли',
          showDivider: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (files.status == LoadStatus.loading)
                const LinearProgressIndicator()
              else if (files.items.isEmpty && files.error == null)
                const Text('Прикріпіть резюме або супровідний лист'),
              for (final attachment in files.items)
                _AttachmentTile(attachment: attachment, files: files),
              if (files.error != null) ...[
                const SizedBox(height: 12),
                ErrorBanner(message: files.error!),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                children: [
                  SecondaryButton(
                    text: files.busy ? 'Зачекайте…' : 'Завантажити файл',
                    icon: Icons.upload_file,
                    onPressed: files.busy ? null : files.pickAndUpload,
                  ),
                  if (files.status == LoadStatus.failed)
                    TextButton(
                      onPressed: files.load,
                      child: const Text('Повторити'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'PDF, DOC, DOCX, PNG, JPG до 5 МБ',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({required this.attachment, required this.files});

  final Attachment attachment;
  final AttachmentsViewModel files;

  Future<void> _copyLink(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: attachment.url));
    if (context.mounted) showInfoSnackBar(context, 'Посилання скопійовано');
  }

  Future<void> _delete(BuildContext context) async {
    final bool confirmed = await showConfirmDialog(
      context,
      title: 'Видалити файл?',
      message: '«${attachment.name}» буде видалено зі сховища назавжди.',
      confirmText: 'Видалити',
      destructive: true,
    );
    if (confirmed) await files.remove(attachment);
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        attachment.contentType.startsWith('image/')
            ? Icons.image
            : Icons.description,
      ),
      title: Text(attachment.name),
      subtitle: Text(
        '${attachment.sizeLabel} · ${formatDate(attachment.uploadedAt)}',
      ),
      trailing: Wrap(
        children: [
          IconButton(
            tooltip: 'Копіювати посилання',
            icon: const Icon(Icons.link),
            onPressed: () => _copyLink(context),
          ),
          IconButton(
            tooltip: 'Видалити файл',
            icon: const Icon(Icons.delete),
            onPressed: files.busy ? null : () => _delete(context),
          ),
        ],
      ),
    );
  }
}
