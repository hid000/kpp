import 'package:flutter/material.dart';

import '../../core/models/interview.dart';
import '../../core/utils/date_format.dart';
import '../../core/widgets/widgets.dart';
import '../../routes/app_routes.dart';
import 'interview_actions.dart';

class InterviewDetailsScreen extends StatelessWidget {
  const InterviewDetailsScreen({super.key, required this.interviewId});

  final String? interviewId;

  @override
  Widget build(BuildContext context) {
    return StoreView(
      builder: (context, store) {
        final Interview? interview = store.interviewById(interviewId);
        return AppShell(
          selectedIndex: 3,
          title: interview?.title ?? 'Співбесіда',
          showBack: true,
          body: interview == null
              ? const EmptyState(
                  icon: Icons.search_off,
                  message: 'Співбесіду не знайдено',
                )
              : _body(context, interview),
        );
      },
    );
  }

  Widget _body(BuildContext context, Interview interview) {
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
                AppRoutes.interviewForm,
                arguments: (id: interview.id, vacancyId: null),
              ),
            ),
            DangerTextButton(
              text: 'Видалити',
              icon: Icons.delete,
              onPressed: () async {
                final NavigatorState navigator = Navigator.of(context);
                if (await confirmDeleteInterview(context, interview)) {
                  navigator.maybePop();
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 20),
        SectionCard(
          title: 'Деталі співбесіди',
          showDivider: false,
          child: Wrap(
            spacing: 48,
            runSpacing: 24,
            children: [
              InfoField(label: 'Дата', value: formatDate(interview.dateTime)),
              InfoField(label: 'Час', value: interview.time),
              InfoField(
                label: 'Місце',
                value: interview.place.isEmpty ? '—' : interview.place,
              ),
              InfoField(label: 'Компанія', value: interview.company),
              InfoField(label: 'Посада', value: interview.position),
              InfoField(
                label: 'Статус',
                value: interview.isPast ? 'Минула' : 'Запланована',
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.vacancyDetails,
              arguments: interview.vacancyId,
            ),
            icon: const Icon(Icons.work),
            label: const Text('Відкрити вакансію'),
          ),
        ),
      ],
    );
  }
}
