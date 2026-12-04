import '../models/stage.dart';
import '../models/vacancy.dart';
import '../services/analytics_service.dart';
import 'save_view_model.dart';

/// Створення ([original] == null) та редагування вакансії.
class VacancyEditorViewModel extends SaveViewModel {
  VacancyEditorViewModel(
    super.store, {
    required this.analytics,
    String? vacancyId,
  }) : original = store.vacancyById(vacancyId);

  final AnalyticsService analytics;
  final Vacancy? original;

  /// Id нової вакансії сталий, тож повтор після помилки не створить дубль.
  late final String _id = original?.id ?? store.newId('v');

  bool get isNew => original == null;

  Future<bool> submit({
    required String title,
    required String company,
    required Stage stage,
    required String location,
    required DateTime? appliedAt,
    required String workFormat,
    required String salary,
    required String link,
    required String notes,
  }) async {
    final bool created = isNew;
    final bool ok = await run(
      () => store.saveVacancy(
        Vacancy(
          id: _id,
          title: title.trim(),
          company: company,
          stage: stage,
          location: location.trim(),
          appliedAt: appliedAt,
          workFormat: workFormat,
          salary: salary.trim(),
          link: link.trim(),
          notes: notes.trim(),
          history: original?.history ?? const {},
        ),
      ),
    );
    if (ok) {
      await analytics.logEvent(created ? 'vacancy_created' : 'vacancy_updated');
    }
    return ok;
  }
}
