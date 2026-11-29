import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/company.dart';
import '../../core/state/job_store.dart';
import '../../core/widgets/widgets.dart';
import '../../routes/app_routes.dart';
import 'company_actions.dart';

class CompaniesScreen extends StatefulWidget {
  const CompaniesScreen({super.key});

  @override
  State<CompaniesScreen> createState() => _CompaniesScreenState();
}

class _CompaniesScreenState extends State<CompaniesScreen> {
  // Ефемерний стан: пошук і порядок потрібні лише цьому екрану.
  String _query = '';
  bool _byCity = false;

  List<Company> _visible(List<Company> all) {
    final String needle = _query.trim().toLowerCase();
    String key(Company c) => (_byCity ? c.city : c.name).toLowerCase();
    return [
      for (final c in all)
        if (c.name.toLowerCase().contains(needle) ||
            c.city.toLowerCase().contains(needle))
          c,
    ]..sort((a, b) => key(a).compareTo(key(b)));
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedIndex: 2,
      title: 'Компанії',
      body: StoreView(builder: _content),
    );
  }

  Widget _content(BuildContext context, JobStore store) {
    final List<Company> visible = _visible(store.companies);
    return SliverPage(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 30),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(
                  width: 520,
                  child: AppSearchField(
                    hint: 'Назва або місто компанії',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('За назвою')),
                    ButtonSegment(value: true, label: Text('За містом')),
                  ],
                  selected: {_byCity},
                  onSelectionChanged: (value) =>
                      setState(() => _byCity = value.first),
                ),
                SecondaryButton(
                  text: 'Кошик',
                  icon: Icons.delete_outline,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.trash),
                ),
                PrimaryButton(
                  text: 'Додати компанію',
                  icon: Icons.add,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.companyForm),
                ),
              ],
            ),
          ),
        ),
        if (visible.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.domain_disabled,
              message: 'Компаній не знайдено',
            ),
          )
        else
          SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 460,
              mainAxisExtent: 220,
              crossAxisSpacing: 24,
              mainAxisSpacing: 24,
            ),
            itemCount: visible.length,
            itemBuilder: (context, index) => _CompanyCard(
              company: visible[index],
              vacancyCount: context
                  .read<JobStore>()
                  .vacanciesOf(visible[index].name)
                  .length,
            ),
          ),
      ],
    );
  }
}

/// Відмінювання слова «вакансія» за числом.
String vacanciesLabel(int count) {
  final int mod10 = count % 10;
  final int mod100 = count % 100;
  if (mod10 == 1 && mod100 != 11) return '$count вакансія';
  if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
    return '$count вакансії';
  }
  return '$count вакансій';
}

class _CompanyCard extends StatelessWidget {
  const _CompanyCard({required this.company, required this.vacancyCount});

  final Company company;
  final int vacancyCount;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.companyDetails,
          arguments: company.id,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  InitialsAvatar(text: company.name[0], size: 60),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          company.name,
                          style: text.titleLarge,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${company.city} · ${company.industry}',
                          style: text.bodyMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              const Divider(),
              Row(
                children: [
                  const Icon(Icons.work, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      vacanciesLabel(vacancyCount),
                      style: text.titleMedium,
                    ),
                  ),
                  EditDeleteActions(
                    onEdit: () => Navigator.pushNamed(
                      context,
                      AppRoutes.companyForm,
                      arguments: company.id,
                    ),
                    onDelete: () => confirmMoveCompanyToTrash(context, company),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
