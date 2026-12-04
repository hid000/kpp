import 'package:flutter/material.dart';

import '../../core/models/stage.dart';
import '../../core/models/vacancy.dart';
import '../../core/services/app_services.dart';
import '../../core/state/job_store.dart';
import '../../core/state/vacancy_filter.dart';
import '../../core/widgets/widgets.dart';
import '../../routes/app_routes.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedIndex: 0,
      title: 'Головна',
      body: StoreView(builder: _content),
    );
  }

  Widget _content(BuildContext context, JobStore store) {
    final TextTheme text = Theme.of(context).textTheme;
    final List<Vacancy> recent = VacancyFilter()
        .apply(store.vacancies, VacancySort.newest)
        .take(4)
        .toList();

    return PageBody(
      children: [
        Text(
          'Вітаємо, ${AppServices.of(context).auth.currentUser?.firstName ?? ''}!',
          style: text.headlineLarge,
        ),
        const SizedBox(height: 8),
        Text(
          'Ось що відбувається з вашим пошуком роботи',
          style: text.titleMedium,
        ),
        const SizedBox(height: 32),
        if (store.isEmpty) ...[
          const _DemoDataCard(),
          const SizedBox(height: 32),
        ],
        _StatsGrid(store: store),
        const SizedBox(height: 40),
        ResponsiveColumns(
          main: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionCard(
                title: 'Найближчі співбесіди',
                trailing: const _AllButton(route: AppRoutes.interviews),
                child: Column(
                  children: [
                    for (final (i, interview)
                        in store.upcomingInterviews.take(3).indexed) ...[
                      if (i > 0) const Divider(),
                      InterviewRow(
                        interview: interview,
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.interviewDetails,
                          arguments: interview.id,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 30),
              SectionCard(
                title: 'Останні вакансії',
                trailing: const _AllButton(route: AppRoutes.vacancies),
                child: Column(
                  children: [
                    for (final (i, vacancy) in recent.indexed) ...[
                      if (i > 0) const Divider(),
                      _RecentVacancyRow(vacancy: vacancy),
                    ],
                  ],
                ),
              ),
            ],
          ),
          side: _FunnelCard(funnel: store.funnel),
        ),
      ],
    );
  }
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.store});

  final JobStore store;

  @override
  Widget build(BuildContext context) {
    final List<StatCard> cards = [
      StatCard(
        icon: Icons.work,
        value: '${store.vacancies.length}',
        label: 'Усього вакансій',
      ),
      StatCard(
        icon: Icons.check,
        value: '${store.activeApplications}',
        label: 'Активні заявки',
      ),
      StatCard(
        icon: Icons.event,
        value: '${store.interviewsThisWeek}',
        label: 'Співбесіди (7 днів)',
      ),
      StatCard(
        icon: Icons.person,
        value: '${store.offers}',
        label: 'Пропозиції',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const double gap = 30;
        final int columns = constraints.maxWidth >= 1100
            ? 4
            : constraints.maxWidth >= 520
            ? 2
            : 1;
        final double width =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap / 2,
          children: [
            for (final card in cards) SizedBox(width: width, child: card),
          ],
        );
      },
    );
  }
}

class _AllButton extends StatelessWidget {
  const _AllButton({required this.route});

  final String route;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: () =>
          Navigator.pushNamedAndRemoveUntil(context, route, (_) => false),
      style: TextButton.styleFrom(textStyle: const TextStyle(fontSize: 16)),
      child: const Text('Усі'),
    );
  }
}

class _RecentVacancyRow extends StatelessWidget {
  const _RecentVacancyRow({required this.vacancy});

  final Vacancy vacancy;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool narrow = MediaQuery.sizeOf(context).width < 700;

    return InkWell(
      onTap: () => Navigator.pushNamed(
        context,
        AppRoutes.vacancyDetails,
        arguments: vacancy.id,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: narrow
            ? Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(vacancy.title, style: text.titleMedium),
                        Text(vacancy.company, style: text.bodyMedium),
                      ],
                    ),
                  ),
                  StageChip(stage: vacancy.stage),
                ],
              )
            : Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(vacancy.title, style: text.titleMedium),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(vacancy.company, style: text.titleMedium),
                  ),
                  Expanded(
                    flex: 4,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: StageChip(stage: vacancy.stage),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _FunnelCard extends StatelessWidget {
  const _FunnelCard({required this.funnel});

  final Map<Stage, int> funnel;

  @override
  Widget build(BuildContext context) {
    final int max = funnel.values.reduce((a, b) => a > b ? a : b);
    return SectionCard(
      title: 'Воронка заявок',
      showDivider: false,
      child: Column(
        children: [
          for (final Stage stage in Stage.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 30),
              child: FunnelBar(
                stage: stage,
                value: funnel[stage] ?? 0,
                max: max,
              ),
            ),
        ],
      ),
    );
  }
}

/// Пропозиція для порожнього облікового запису.
class _DemoDataCard extends StatefulWidget {
  const _DemoDataCard();

  @override
  State<_DemoDataCard> createState() => _DemoDataCardState();
}

class _DemoDataCardState extends State<_DemoDataCard> {
  bool _loading = false;

  Future<void> _import() async {
    setState(() => _loading = true);
    await runStoreAction(
      context,
      (store) => store.importDemoData(),
      success: 'Приклади додано',
    );
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Поки що порожньо',
      showDivider: false,
      child: Wrap(
        spacing: 20,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text(
            'Додайте першу вакансію або заповніть обліковий запис прикладами.',
          ),
          PrimaryButton(
            text: 'Додати приклади',
            icon: Icons.auto_awesome,
            loading: _loading,
            onPressed: _import,
          ),
        ],
      ),
    );
  }
}
