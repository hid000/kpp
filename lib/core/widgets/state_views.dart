import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/job_store.dart';

/// Показує вміст після завантаження даних; до того — індикатор, а при
/// помилці — кнопку повторної спроби.
class StoreView extends StatelessWidget {
  const StoreView({super.key, required this.builder});

  final Widget Function(BuildContext context, JobStore store) builder;

  @override
  Widget build(BuildContext context) {
    return Consumer<JobStore>(
      builder: (context, store, _) => switch (store.status) {
        LoadStatus.loading => const Center(child: CircularProgressIndicator()),
        LoadStatus.failed => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Не вдалося завантажити дані'),
              if (store.loadError != null) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(store.loadError!, textAlign: TextAlign.center),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: store.load,
                child: const Text('Повторити'),
              ),
            ],
          ),
        ),
        LoadStatus.ready => builder(context, store),
      },
    );
  }
}

/// Повідомлення для порожнього списку або відсутнього запису.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: colors.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}

/// Чекає на зміну даних і показує [success] або причину невдачі.
Future<bool> runStoreAction(
  BuildContext context,
  Future<bool> Function(JobStore store) action, {
  String? success,
}) async {
  final JobStore store = context.read<JobStore>();
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final bool ok = await action(store);
  final String? message = ok ? success : store.actionError;
  if (message != null) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }
  return ok;
}
