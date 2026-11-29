import 'package:flutter/foundation.dart';

import '../data/job_repository.dart';
import '../models/company.dart';
import '../models/interview.dart';
import '../models/stage.dart';
import '../models/vacancy.dart';
import '../services/error_reporter.dart';

enum LoadStatus { loading, ready, failed }

/// Стан списків (вакансії, компанії, співбесіди) та операції над ними.
/// Віджети читають дані через Provider і перебудовуються після
/// [notifyListeners].
class JobStore extends ChangeNotifier {
  JobStore(this._repository, {ErrorReporter errors = const NoopErrorReporter()})
    : _errors = errors;

  final JobRepository _repository;
  final ErrorReporter _errors;

  LoadStatus _status = LoadStatus.loading;
  List<Vacancy> _vacancies = [];
  List<Company> _companies = [];
  List<Interview> _interviews = [];
  int _lastId = 0;

  LoadStatus get status => _status;

  Future<void> load() async {
    _status = LoadStatus.loading;
    notifyListeners();
    try {
      final JobData data = await _repository.load();
      _vacancies = List.of(data.vacancies);
      _companies = List.of(data.companies);
      _interviews = List.of(data.interviews);
      _status = LoadStatus.ready;
    } catch (e, stackTrace) {
      await _errors.recordError(e, stackTrace, reason: 'Завантаження даних');
      _status = LoadStatus.failed;
    }
    notifyListeners();
  }

  String newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_lastId++}';

  // ---------------------------------------------------------------- читання

  List<Vacancy> get vacancies =>
      List.unmodifiable(_vacancies.where((v) => !v.isDeleted));

  List<Company> get companies =>
      List.unmodifiable(_companies.where((c) => !c.isDeleted));

  List<Vacancy> get trashedVacancies =>
      List.unmodifiable(_vacancies.where((v) => v.isDeleted));

  List<Company> get trashedCompanies =>
      List.unmodifiable(_companies.where((c) => c.isDeleted));

  /// Співбесіди вакансій, що не в Кошику, за зростанням дати.
  List<Interview> get interviews {
    final Set<String> active = {for (final v in vacancies) v.id};
    return _interviews.where((i) => active.contains(i.vacancyId)).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  List<Interview> get upcomingInterviews =>
      interviews.where((i) => !i.isPast).toList();

  /// Минулі — від найновіших.
  List<Interview> get pastInterviews =>
      interviews.where((i) => i.isPast).toList().reversed.toList();

  Vacancy? vacancyById(String? id) =>
      vacancies.where((v) => v.id == id).firstOrNull;

  Company? companyById(String? id) =>
      companies.where((c) => c.id == id).firstOrNull;

  Interview? interviewById(String? id) =>
      interviews.where((i) => i.id == id).firstOrNull;

  List<Vacancy> vacanciesOf(String company) =>
      vacancies.where((v) => v.company == company).toList();

  List<Interview> interviewsOf(String vacancyId) =>
      interviews.where((i) => i.vacancyId == vacancyId).toList();

  /// Кількість заявок на кожному етапі (воронка).
  Map<Stage, int> get funnel => {
    for (final stage in Stage.values)
      stage: vacancies.where((v) => v.stage == stage).length,
  };

  int get activeApplications => vacancies
      .where((v) => v.stage != Stage.saved && v.stage != Stage.rejected)
      .length;

  int get offers => funnel[Stage.offer]!;

  int get interviewsThisWeek {
    final DateTime weekLater = DateTime.now().add(const Duration(days: 7));
    return upcomingInterviews
        .where((i) => i.dateTime.isBefore(weekLater))
        .length;
  }

  // --------------------------------------------------------------- вакансії

  /// Створює вакансію або замінює наявну з тим самим id. Зміна етапу
  /// фіксується в історії.
  Future<void> saveVacancy(Vacancy vacancy) {
    final int index = _vacancies.indexWhere((v) => v.id == vacancy.id);
    final Vacancy? old = index < 0 ? null : _vacancies[index];
    final Vacancy saved = old?.stage == vacancy.stage
        ? vacancy
        : vacancy.copyWith(
            history: {...vacancy.history, vacancy.stage: DateTime.now()},
          );
    if (index < 0) {
      _vacancies.insert(0, saved);
    } else {
      _vacancies[index] = saved;
      _interviews = [
        for (final i in _interviews)
          i.vacancyId == saved.id
              ? i.copyWith(company: saved.company, position: saved.title)
              : i,
      ];
    }
    return _commit();
  }

  Future<void> setStage(String vacancyId, Stage stage) {
    final Vacancy? vacancy = vacancyById(vacancyId);
    if (vacancy == null || vacancy.stage == stage) return Future.value();
    return saveVacancy(vacancy.copyWith(stage: stage));
  }

  Future<void> moveVacancyToTrash(String id) =>
      _setVacancyDeleted(id, DateTime.now());

  Future<void> restoreVacancy(String id) => _setVacancyDeleted(id, null);

  Future<void> _setVacancyDeleted(String id, DateTime? deletedAt) {
    _vacancies = [
      for (final v in _vacancies)
        v.id == id ? v.copyWith(deletedAt: () => deletedAt) : v,
    ];
    return _commit();
  }

  /// Остаточне видалення разом зі співбесідами.
  Future<void> deleteVacancyForever(String id) {
    _vacancies.removeWhere((v) => v.id == id);
    _interviews.removeWhere((i) => i.vacancyId == id);
    return _commit();
  }

  // --------------------------------------------------------------- компанії

  /// Перейменування компанії оновлює її вакансії та співбесіди.
  Future<void> saveCompany(Company company) {
    final int index = _companies.indexWhere((c) => c.id == company.id);
    if (index < 0) {
      _companies.add(company);
    } else {
      final String oldName = _companies[index].name;
      _companies[index] = company;
      if (oldName != company.name) {
        _vacancies = [
          for (final v in _vacancies)
            v.company == oldName ? v.copyWith(company: company.name) : v,
        ];
        _interviews = [
          for (final i in _interviews)
            i.company == oldName ? i.copyWith(company: company.name) : i,
        ];
      }
    }
    return _commit();
  }

  Future<void> moveCompanyToTrash(String id) =>
      _setCompanyDeleted(id, DateTime.now());

  Future<void> restoreCompany(String id) => _setCompanyDeleted(id, null);

  Future<void> _setCompanyDeleted(String id, DateTime? deletedAt) {
    _companies = [
      for (final c in _companies)
        c.id == id ? c.copyWith(deletedAt: () => deletedAt) : c,
    ];
    return _commit();
  }

  Future<void> deleteCompanyForever(String id) {
    _companies.removeWhere((c) => c.id == id);
    return _commit();
  }

  // ------------------------------------------------------------- співбесіди

  Future<void> saveInterview(Interview interview) {
    final int index = _interviews.indexWhere((i) => i.id == interview.id);
    if (index < 0) {
      _interviews.add(interview);
    } else {
      _interviews[index] = interview;
    }
    return _commit();
  }

  Future<void> deleteInterview(String id) {
    _interviews.removeWhere((i) => i.id == id);
    return _commit();
  }

  /// Спершу оновлює інтерфейс, потім зберігає знімок у репозиторії.
  Future<void> _commit() async {
    notifyListeners();
    try {
      await _repository.save(
        JobData(
          vacancies: List.of(_vacancies),
          companies: List.of(_companies),
          interviews: List.of(_interviews),
        ),
      );
    } catch (e, stackTrace) {
      await _errors.recordError(e, stackTrace, reason: 'Збереження даних');
    }
  }
}
