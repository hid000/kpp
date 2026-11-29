import 'package:flutter/material.dart';

import '../../core/models/company.dart';
import '../../core/models/vacancy.dart';
import '../../core/state/job_store.dart';
import '../../core/widgets/widgets.dart';
import '../../routes/app_routes.dart';
import 'company_actions.dart';

class CompanyDetailsScreen extends StatelessWidget {
  const CompanyDetailsScreen({super.key, required this.companyId});

  final String? companyId;

  @override
  Widget build(BuildContext context) {
    return StoreView(
      builder: (context, store) {
        final Company? company = store.companyById(companyId);
        return AppShell(
          selectedIndex: 2,
          title: company?.name ?? 'Компанія',
          showBack: true,
          body: company == null
              ? const EmptyState(
                  icon: Icons.search_off,
                  message: 'Компанію не знайдено',
                )
              : _body(context, store, company),
        );
      },
    );
  }

  Widget _body(BuildContext context, JobStore store, Company company) {
    String orDash(String value) => value.isEmpty ? '—' : value;
    final List<Vacancy> vacancies = store.vacanciesOf(company.name);
    return PageBody(
      children: [
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 16,
          children: [
            SecondaryButton(
              text: 'Редагувати',
              icon: Icons.edit,
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.companyForm,
                arguments: company.id,
              ),
            ),
            DangerTextButton(
              text: 'Видалити',
              icon: Icons.delete,
              onPressed: () async {
                final NavigatorState navigator = Navigator.of(context);
                if (await confirmMoveCompanyToTrash(context, company)) {
                  navigator.maybePop();
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 20),
        SectionCard(
          title: 'Про компанію',
          showDivider: false,
          child: Wrap(
            spacing: 48,
            runSpacing: 24,
            children: [
              InfoField(label: 'Місто', value: orDash(company.city)),
              InfoField(label: 'Сфера', value: orDash(company.industry)),
              InfoField(label: 'Вебсайт', value: orDash(company.website)),
              InfoField(label: 'Нотатки', value: orDash(company.notes)),
            ],
          ),
        ),
        const SizedBox(height: 30),
        SectionCard(
          title: 'Вакансії компанії',
          child: vacancies.isEmpty
              ? const EmptyState(
                  icon: Icons.work_outline,
                  message: 'Вакансій ще немає',
                )
              : Column(
                  children: [
                    for (final vacancy in vacancies)
                      ListTile(
                        title: Text(vacancy.title),
                        subtitle: Text(vacancy.location),
                        trailing: StageChip(stage: vacancy.stage),
                        onTap: () => Navigator.pushNamed(
                          context,
                          AppRoutes.vacancyDetails,
                          arguments: vacancy.id,
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
