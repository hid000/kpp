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
