import 'package:flutter/material.dart';

import '../../core/state/job_store.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/widgets.dart';

typedef _TrashItem = ({
  IconData icon,
  String title,
  DateTime deletedAt,
  VoidCallback restore,
  VoidCallback delete,
});

/// Переміщені до Кошика вакансії й компанії: відновлення або видалення.
class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedIndex: 1,
      title: 'Кошик',
      showBack: true,
      body: StoreView(builder: _content),
    );
  }

  Widget _content(BuildContext context, JobStore store) {
    final List<_TrashItem> items = [
      for (final v in store.trashedVacancies)
        (
          icon: Icons.work,
          title: '${v.title} · ${v.company}',
          deletedAt: v.deletedAt!,
          restore: () => runStoreAction(context, (s) => s.restoreVacancy(v.id)),
          delete: () =>
              runStoreAction(context, (s) => s.deleteVacancyForever(v.id)),
        ),
      for (final c in store.trashedCompanies)
        (
          icon: Icons.domain,
          title: c.name,
          deletedAt: c.deletedAt!,
          restore: () => runStoreAction(context, (s) => s.restoreCompany(c.id)),
          delete: () =>
              runStoreAction(context, (s) => s.deleteCompanyForever(c.id)),
        ),
    ];

    if (items.isEmpty) {
      return const EmptyState(
        icon: Icons.delete_outline,
        message: 'Кошик порожній',
      );
    }

    return ListView.separated(
      padding: pagePadding(context),
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(),
      itemBuilder: (context, index) {
        final _TrashItem item = items[index];
        return ListTile(
          leading: Icon(item.icon),
          title: Text(item.title),
          subtitle: Text('Видалено ${formatDate(item.deletedAt)}'),
          trailing: Wrap(
            children: [
              IconButton(
                tooltip: 'Відновити',
                icon: const Icon(Icons.restore),
                onPressed: item.restore,
              ),
              IconButton(
                tooltip: 'Видалити назавжди',
                icon: const Icon(Icons.delete_forever),
                onPressed: () async {
                  final bool confirmed = await showConfirmDialog(
                    context,
                    title: 'Видалити назавжди?',
                    message: '«${item.title}» неможливо буде відновити.',
                    confirmText: 'Видалити',
                    destructive: true,
                  );
                  if (confirmed) item.delete();
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
