import 'package:flutter/material.dart';

import '../../core/models/interview.dart';
import '../../core/state/job_store.dart';
import '../../core/widgets/widgets.dart';
import '../../routes/app_routes.dart';
import 'interview_actions.dart';
import 'widgets/month_calendar.dart';

class InterviewsScreen extends StatelessWidget {
  const InterviewsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selectedIndex: 3,
      title: 'Співбесіди',
      body: StoreView(builder: _content),
    );
  }

  Widget _content(BuildContext context, JobStore store) {
    // На вузькому екрані календар стає окремою вкладкою.
    final bool wide = MediaQuery.sizeOf(context).width >= 1100;
    final Widget calendar = SingleChildScrollView(
      child: MonthCalendar(
        dates: [for (final i in store.interviews) i.dateTime],
      ),
    );

    final Widget lists = DefaultTabController(
      key: ValueKey(wide),
      length: wide ? 2 : 3,
      child: Column(
        children: [
          TabBar(
            tabs: [
              const Tab(text: 'Заплановані'),
              const Tab(text: 'Минулі'),
              if (!wide) const Tab(text: 'Календар'),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: TabBarView(
              children: [
                _InterviewList(
                  interviews: store.upcomingInterviews,
                  empty: 'Запланованих співбесід немає',
                ),
                _InterviewList(
                  interviews: store.pastInterviews,
                  empty: 'Минулих співбесід немає',
                ),
                if (!wide) calendar,
              ],
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: pagePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: PrimaryButton(
              text: 'Запланувати співбесіду',
              icon: Icons.add,
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.interviewForm),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: lists),
                      const SizedBox(width: 30),
                      Expanded(child: calendar),
                    ],
                  )
                : lists,
          ),
        ],
      ),
    );
  }
}

class _InterviewList extends StatelessWidget {
  const _InterviewList({required this.interviews, required this.empty});

  final List<Interview> interviews;
  final String empty;

  @override
  Widget build(BuildContext context) {
    if (interviews.isEmpty) {
      return EmptyState(icon: Icons.event_busy, message: empty);
    }
    return ListView.builder(
      itemCount: interviews.length,
      itemBuilder: (context, index) {
        final Interview interview = interviews[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InterviewCard(
            interview: interview,
            onTap: () => Navigator.pushNamed(
              context,
              AppRoutes.interviewDetails,
              arguments: interview.id,
            ),
            onEdit: () => Navigator.pushNamed(
              context,
              AppRoutes.interviewForm,
              arguments: (id: interview.id, vacancyId: null),
            ),
            onDelete: () => confirmDeleteInterview(context, interview),
          ),
        );
      },
    );
  }
}
