import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/models/stage.dart';
import '../../core/models/vacancy.dart';
import '../../core/state/job_store.dart';
import '../../core/state/settings_model.dart';
import '../../core/state/vacancy_filter.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/widgets.dart';
import '../../routes/app_routes.dart';
import 'vacancy_actions.dart';

class VacanciesScreen extends StatefulWidget {
  const VacanciesScreen({super.key});

  @override
  State<VacanciesScreen> createState() => _VacanciesScreenState();
}

class _VacanciesScreenState extends State<VacanciesScreen> {
  final FocusNode _search = FocusNode();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, control: true):
            _search.requestFocus,
      },
      child: Focus(
        autofocus: true,
        child: AppShell(
          selectedIndex: 1,
          title: 'Вакансії',
          body: StoreView(builder: _content),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, JobStore store) {
    final VacancyFilter filter = context.watch<VacancyFilter>();
    final SettingsModel settings = context.watch<SettingsModel>();
    final List<Vacancy> visible = filter.apply(
      store.vacancies,
      settings.vacancySort,
    );
    // Таблиця з шести колонок вміщується лише на широкому екрані.
    final bool narrow = MediaQuery.sizeOf(context).width < 1100;

    return SliverPage(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 16,
                children: [
                  SizedBox(
                    width: 520,
                    child: AppSearchField(
                      hint: 'Посада або компанія',
                      shortcut: 'Ctrl K',
                      focusNode: _search,
                      initialValue: filter.query,
                      onChanged: (value) => filter.query = value,
                    ),
                  ),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      SecondaryButton(
                        text: 'Кошик',
                        icon: Icons.delete_outline,
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.trash),
                      ),
                      PrimaryButton(
                        text: 'Додати вакансію',
                        icon: Icons.add,
                        onPressed: () =>
                            Navigator.pushNamed(context, AppRoutes.vacancyForm),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _filterChip(filter, 'Усі', null),
                  for (final stage in Stage.values)
                    _filterChip(filter, stage.label, stage),
                  const SizedBox(width: 12),
                  DropdownButton<VacancySort>(
                    value: settings.vacancySort,
                    underline: const SizedBox.shrink(),
                    items: [
                      for (final sort in VacancySort.values)
                        DropdownMenuItem(value: sort, child: Text(sort.label)),
                    ],
                    onChanged: (sort) => settings.setVacancySort(sort!),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Показано ${visible.length} з ${store.vacancies.length}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
        if (visible.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.work_outline,
              message: 'Вакансій не знайдено',
            ),
          )
        else ...[
          if (!narrow) const SliverToBoxAdapter(child: _TableHeader()),
          SliverList.separated(
            itemCount: visible.length,
            separatorBuilder: (_, _) => SizedBox(height: narrow ? 12 : 4),
            itemBuilder: (context, index) => narrow
                ? _VacancyCard(vacancy: visible[index])
                : _VacancyRow(vacancy: visible[index]),
          ),
        ],
      ],
    );
  }

  Widget _filterChip(VacancyFilter filter, String label, Stage? stage) {
    return ChoiceChip(
      label: Text(label),
      labelStyle: const TextStyle(fontSize: 16),
      showCheckmark: false,
      selected: filter.stage == stage,
      onSelected: (_) => filter.stage = stage,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
  }
}

const List<int> _flex = [4, 3, 3, 2, 3, 2];

Widget _tableRow(List<Widget> cells, {double height = 76}) => SizedBox(
  height: height,
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Row(
      children: [
        for (int i = 0; i < cells.length; i++)
          Expanded(
            flex: _flex[i],
            child: Align(
              alignment: i == cells.length - 1
                  ? Alignment.center
                  : Alignment.centerLeft,
              child: cells[i],
            ),
          ),
      ],
    ),
  ),
);

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextStyle? style = Theme.of(
      context,
    ).textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant);
    return ColoredBox(
      color: colors.surfaceContainerLow,
      child: _tableRow(height: 56, [
        for (final label in const [
          'Посада',
          'Компанія',
          'Етап',
          'Подано',
          'Локація',
          'Дії',
        ])
          Text(label, style: style),
      ]),
    );
  }
}

void _openDetails(BuildContext context, Vacancy vacancy) => Navigator.pushNamed(
  context,
  AppRoutes.vacancyDetails,
  arguments: vacancy.id,
);

Widget _actions(BuildContext context, Vacancy vacancy) => EditDeleteActions(
  onEdit: () => Navigator.pushNamed(
    context,
    AppRoutes.vacancyForm,
    arguments: vacancy.id,
  ),
  onDelete: () => confirmMoveVacancyToTrash(context, vacancy),
);

String _applied(Vacancy vacancy) =>
    vacancy.appliedAt == null ? '—' : formatDate(vacancy.appliedAt!);

class _VacancyRow extends StatelessWidget {
  const _VacancyRow({required this.vacancy});

  final Vacancy vacancy;

  @override
  Widget build(BuildContext context) {
    final TextStyle? style = Theme.of(context).textTheme.titleMedium;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: () => _openDetails(context, vacancy),
        child: _tableRow([
          Text(vacancy.title, style: style),
          Text(vacancy.company, style: style),
          StageChip(stage: vacancy.stage),
          Text(_applied(vacancy), style: style),
          Text(vacancy.location, style: style),
          _actions(context, vacancy),
        ]),
      ),
    );
  }
}

class _VacancyCard extends StatelessWidget {
  const _VacancyCard({required this.vacancy});

  final Vacancy vacancy;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetails(context, vacancy),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 8, 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(vacancy.title, style: text.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${vacancy.company} · ${vacancy.location}'
                      ' · ${_applied(vacancy)}',
                      style: text.bodyMedium,
                    ),
                    const SizedBox(height: 10),
                    StageChip(stage: vacancy.stage),
                  ],
                ),
              ),
              _actions(context, vacancy),
            ],
          ),
        ),
      ),
    );
  }
}
