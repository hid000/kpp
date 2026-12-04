import 'package:flutter/material.dart';

import '../../core/models/stage.dart';
import '../../core/models/vacancy.dart';
import '../../core/state/job_store.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/widgets.dart';
import '../../routes/app_routes.dart';
import 'vacancy_actions.dart';
import 'widgets/attachments_card.dart';

class VacancyDetailsScreen extends StatelessWidget {
  const VacancyDetailsScreen({super.key, required this.vacancyId});

  final String? vacancyId;

  @override
  Widget build(BuildContext context) {
    return StoreView(
      builder: (context, store) {
        final Vacancy? vacancy = store.vacancyById(vacancyId);
        return AppShell(
          selectedIndex: 1,
          title: vacancy?.title ?? 'Вакансія',
          showBack: true,
          body: vacancy == null
              ? const EmptyState(
                  icon: Icons.search_off,
                  message: 'Вакансію не знайдено',
                )
              : _body(context, store, vacancy),
        );
      },
    );
  }

  Widget _body(BuildContext context, JobStore store, Vacancy vacancy) {
    final TextTheme text = Theme.of(context).textTheme;
    return PageBody(
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 12,
          children: [
            Text(
              '${vacancy.company} · ${vacancy.location}',
              style: text.titleMedium,
            ),
            Wrap(
              spacing: 16,
              children: [
                SecondaryButton(
                  text: 'Редагувати',
                  icon: Icons.edit,
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.vacancyForm,
                    arguments: vacancy.id,
                  ),
                ),
                DangerTextButton(
                  text: 'Видалити',
                  icon: Icons.delete,
                  onPressed: () async {
                    final NavigatorState navigator = Navigator.of(context);
                    if (await confirmMoveVacancyToTrash(context, vacancy)) {
                      navigator.maybePop();
                    }
                  },
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 20),
        ResponsiveColumns(
          main: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionCard(
                title: 'Інформація про вакансію',
                showDivider: false,
                child: _InfoGrid(vacancy: vacancy),
              ),
              const SizedBox(height: 30),
              AttachmentsCard(vacancyId: vacancy.id),
              const SizedBox(height: 30),
              SectionCard(
                title: 'Співбесіди по вакансії',
                showDivider: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final interview in store.interviewsOf(vacancy.id))
                      InterviewRow(
                        interview: interview,
                        showPlace: true,
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.interviewDetails,
                          arguments: interview.id,
                        ),
                      ),
                    TextButton.icon(
                      onPressed: () => Navigator.pushNamed(
                        context,
                        AppRoutes.interviewForm,
                        arguments: (id: null, vacancyId: vacancy.id),
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Запланувати співбесіду'),
                      style: TextButton.styleFrom(
                        textStyle: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          side: _StagesCard(vacancy: vacancy, store: store),
        ),
      ],
    );
  }
}

class _InfoGrid extends StatelessWidget {
  const _InfoGrid({required this.vacancy});

  final Vacancy vacancy;

  @override
  Widget build(BuildContext context) {
    String orDash(String value) => value.isEmpty ? '—' : value;
    final List<InfoField> fields = [
      InfoField(label: 'Компанія', value: vacancy.company),
      InfoField(label: 'Локація', value: orDash(vacancy.location)),
      InfoField(label: 'Формат роботи', value: vacancy.workFormat),
      InfoField(
        label: 'Зарплатна вилка',
        value: vacancy.salary.isEmpty ? '—' : '${vacancy.salary} грн',
      ),
      InfoField(
        label: 'Дата подання',
        value: vacancy.appliedAt == null ? '—' : formatDate(vacancy.appliedAt!),
      ),
      InfoField(label: 'Посилання', value: orDash(vacancy.link)),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth >= 500
            ? constraints.maxWidth / 2
            : constraints.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              runSpacing: 24,
              children: [
                for (final field in fields)
                  SizedBox(width: width, child: field),
              ],
            ),
            if (vacancy.notes.isNotEmpty) ...[
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 20),
              Text(
                'Нотатки: ${vacancy.notes}',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ],
        );
      },
    );
  }
}

class _StagesCard extends StatelessWidget {
  const _StagesCard({required this.vacancy, required this.store});

  final Vacancy vacancy;
  final JobStore store;

  void _setStage(BuildContext context, Stage stage) {
    if (stage == vacancy.stage) return;
    runStoreAction(
      context,
      (s) => s.setStage(vacancy.id, stage),
      success: 'Етап змінено на «${stage.label}»',
    );
  }

  void _showHistory(BuildContext context) {
    final List<MapEntry<Stage, DateTime>> entries =
        vacancy.history.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Історія змін'),
        content: SizedBox(
          width: 360,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final entry in entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.key.label),
                  trailing: Text(formatDate(entry.value)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Закрити'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Stage? next = switch (vacancy.stage) {
      Stage.saved => Stage.applied,
      Stage.applied => Stage.testTask,
      Stage.testTask => Stage.interview,
      Stage.interview => Stage.offer,
      Stage.offer || Stage.rejected => null,
    };

    return SectionCard(
      title: 'Етапи розгляду заявки',
      showDivider: false,
      trailing: TextButton.icon(
        onPressed: () => _showHistory(context),
        icon: const Icon(Icons.history),
        label: const Text('Історія змін'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StageTimeline(
            current: vacancy.stage,
            dates: {
              for (final entry in vacancy.history.entries)
                entry.key: formatDate(entry.value),
            },
            onSelect: (stage) => _setStage(context, stage),
          ),
          const SizedBox(height: 16),
          Text(
            vacancy.stage == Stage.rejected
                ? 'Отримано відмову. Натисніть на етап, щоб повернути заявку.'
                : 'Натисніть на етап, щоб перевести заявку на нього',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 32),
          if (next != null)
            PrimaryButton(
              text: 'Перейти до: ${next.label}',
              expanded: true,
              onPressed: () => _setStage(context, next),
            ),
          if (vacancy.stage != Stage.rejected) ...[
            const SizedBox(height: 8),
            DangerTextButton(
              text: 'Позначити відмову',
              icon: Icons.block,
              onPressed: () => _setStage(context, Stage.rejected),
            ),
          ],
        ],
      ),
    );
  }
}
