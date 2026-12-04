import '../models/interview.dart';
import '../models/stage.dart';
import '../models/vacancy.dart';
import 'save_view_model.dart';

/// Планування нової співбесіди або редагування наявної.
class InterviewEditorViewModel extends SaveViewModel {
  InterviewEditorViewModel(super.store, {String? interviewId})
    : original = store.interviewById(interviewId);

  final Interview? original;
  late final String _id = original?.id ?? store.newId('i');

  bool get isNew => original == null;

  Future<bool> submit({
    required String vacancyId,
    required String title,
    required DateTime dateTime,
    required String place,
  }) => run(() {
    final Vacancy vacancy = store.vacancyById(vacancyId)!;
    return store.saveInterview(
      Interview(
        id: _id,
        vacancyId: vacancy.id,
        title: title.trim(),
        company: vacancy.company,
        position: vacancy.title,
        dateTime: dateTime,
        place: place.trim(),
        stage: original?.stage ?? Stage.interview,
      ),
    );
  });
}
