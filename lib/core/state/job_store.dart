import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/data_failure.dart';
import '../data/mock_data.dart';
import '../data/repositories.dart';
import '../files/file_storage.dart';
import '../models/attachment.dart';
import '../models/company.dart';
import '../models/interview.dart';
import '../models/stage.dart';
import '../models/vacancy.dart';
import '../services/error_reporter.dart';

enum LoadStatus { loading, ready, failed }

/// Стан списків (вакансії, компанії, співбесіди) та операції над ними.
/// Кожна зміна спершу записується в репозиторій і лише після успіху
/// потрапляє в інтерфейс. Віджети читають дані через Provider.
class JobStore extends ChangeNotifier {
  JobStore(
    this._repositories, {
    ErrorReporter errors = const NoopErrorReporter(),
    FileStorage files = const DisabledFileStorage(),
    Stream<String?>? userIds,
  }) : _errors = errors,
       _files = files {
    // Дані належать користувачу: після входу чи виходу їх треба перечитати.
    _subscription = userIds?.listen(_onUser);
  }

  final Repositories _repositories;
  final ErrorReporter _errors;
  final FileStorage _files;
  StreamSubscription<String?>? _subscription;
  String? _userId;
  int _generation = 0;
  bool _disposed = false;

  LoadStatus _status = LoadStatus.loading;
  List<Vacancy> _vacancies = [];
  List<Company> _companies = [];
  List<Interview> _interviews = [];
  int _lastId = 0;

  String? _loadError;
  String? _actionError;

  LoadStatus get status => _status;

  /// Чому не вдалося завантажити дані.
  String? get loadError => _loadError;

  /// Помилка останньої операції зміни даних.
  String? get actionError => _actionError;

  bool get isEmpty =>
      _vacancies.isEmpty && _companies.isEmpty && _interviews.isEmpty;

  void _onUser(String? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _generation++;
    _vacancies = [];
    _companies = [];
    _interviews = [];
    if (userId == null) {
      _status = LoadStatus.loading;
      notifyListeners();
    } else {
      load();
    }
  }

  /// Завантажує всі списки з репозиторіїв.
  Future<void> load() async {
    final int generation = ++_generation;
    _status = LoadStatus.loading;
    _loadError = null;
    notifyListeners();
    try {
      final List<Vacancy> vacancies = await _repositories.vacancies
          .getVacancies();
      final List<Company> companies = await _repositories.companies
          .getCompanies();
      final List<Interview> interviews = await _repositories.interviews
          .getInterviews();
      // Поки тривав запит, міг змінитися користувач.
      if (generation != _generation) return;
      // Firestore повертає документи за id, тож порядок задаємо самі.
      _vacancies = vacancies
        ..sort((a, b) => _created(b).compareTo(_created(a)));
      _companies = companies..sort((a, b) => a.name.compareTo(b.name));
      _interviews = interviews;
      _status = LoadStatus.ready;
    } catch (e, stackTrace) {
      if (generation != _generation) return;
      _loadError = _message(e);
      _status = LoadStatus.failed;
      await _errors.recordError(e, stackTrace, reason: 'Завантаження даних');
    }
    notifyListeners();
  }

  static DateTime _created(Vacancy v) => v.history.values.fold(
    DateTime.now(),
    (first, date) => date.isBefore(first) ? date : first,
  );

  static String _message(Object error) => switch (error) {
    DataFailure(:final message) => message,
    StorageFailure(:final message) => message,
    _ => 'Не вдалося виконати операцію. Спробуйте ще раз.',
  };

  /// Виконує зміну: спершу [remote], після успіху [local]. Повертає false і
  /// заповнює [actionError], якщо сталася помилка.
  Future<bool> _mutate(
    String reason,
    Future<void> Function() remote,
    void Function() local,
  ) async {
    _actionError = null;
    try {
      await remote();
    } catch (e, stackTrace) {
      _actionError = _message(e);
      await _errors.recordError(e, stackTrace, reason: reason);
      notifyListeners();
      return false;
    }
    local();
    notifyListeners();
    return true;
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
  Future<bool> saveVacancy(Vacancy vacancy) {
    final Vacancy? old = _vacancies
        .where((v) => v.id == vacancy.id)
        .firstOrNull;
    final Vacancy saved = old?.stage == vacancy.stage
        ? vacancy
        : vacancy.copyWith(
            history: {...vacancy.history, vacancy.stage: DateTime.now()},
          );
    // Співбесіди зберігають копію назви компанії та посади.
    final List<Interview> linked = [
      for (final i in _interviews)
        if (i.vacancyId == saved.id &&
            (i.company != saved.company || i.position != saved.title))
          i.copyWith(company: saved.company, position: saved.title),
    ];
    return _mutate(
      'Збереження вакансії',
      () async {
        await _repositories.vacancies.saveVacancy(saved);
        for (final interview in linked) {
          await _repositories.interviews.saveInterview(interview);
        }
      },
      () {
        _upsert(_vacancies, saved, (v) => v.id, atStart: true);
        for (final interview in linked) {
          _upsert(_interviews, interview, (i) => i.id);
        }
      },
    );
  }

  Future<bool> setStage(String vacancyId, Stage stage) {
    final Vacancy? vacancy = vacancyById(vacancyId);
    if (vacancy == null || vacancy.stage == stage) return Future.value(true);
    return saveVacancy(vacancy.copyWith(stage: stage));
  }

  Future<bool> moveVacancyToTrash(String id) =>
      _setVacancyDeleted(id, DateTime.now());

  Future<bool> restoreVacancy(String id) => _setVacancyDeleted(id, null);

  Future<bool> _setVacancyDeleted(String id, DateTime? deletedAt) {
    final Vacancy changed = _vacancies
        .firstWhere((v) => v.id == id)
        .copyWith(deletedAt: () => deletedAt);
    return _mutate(
      'Переміщення вакансії',
      () => _repositories.vacancies.saveVacancy(changed),
      () => _upsert(_vacancies, changed, (v) => v.id),
    );
  }

  /// Остаточне видалення разом зі співбесідами та прикріпленими файлами.
  Future<bool> deleteVacancyForever(String id) {
    final List<Interview> linked = [
      for (final i in _interviews)
        if (i.vacancyId == id) i,
    ];
    return _mutate(
      'Видалення вакансії',
      () async {
        final List<Attachment> attached = await _repositories.attachments
            .getAttachments(id);
        for (final attachment in attached) {
          try {
            await _files.delete(attachment.path);
          } on StorageFailure catch (e, stackTrace) {
            // Недоступне сховище не повинно блокувати видалення запису.
            await _errors.recordError(e, stackTrace, reason: 'Видалення файлу');
          }
          await _repositories.attachments.deleteAttachment(id, attachment.id);
        }
        for (final interview in linked) {
          await _repositories.interviews.deleteInterview(interview.id);
        }
        await _repositories.vacancies.deleteVacancy(id);
      },
      () {
        _vacancies.removeWhere((v) => v.id == id);
        _interviews.removeWhere((i) => i.vacancyId == id);
      },
    );
  }

  // --------------------------------------------------------------- компанії

  /// Перейменування компанії оновлює її вакансії та співбесіди.
  Future<bool> saveCompany(Company company) {
    final String? oldName = _companies
        .where((c) => c.id == company.id)
        .firstOrNull
        ?.name;
    final bool renamed = oldName != null && oldName != company.name;
    final List<Vacancy> vacancies = [
      for (final v in _vacancies)
        if (renamed && v.company == oldName) v.copyWith(company: company.name),
    ];
    final List<Interview> interviews = [
      for (final i in _interviews)
        if (renamed && i.company == oldName) i.copyWith(company: company.name),
    ];
    return _mutate(
      'Збереження компанії',
      () async {
        await _repositories.companies.saveCompany(company);
        for (final vacancy in vacancies) {
          await _repositories.vacancies.saveVacancy(vacancy);
        }
        for (final interview in interviews) {
          await _repositories.interviews.saveInterview(interview);
        }
      },
      () {
        _upsert(_companies, company, (c) => c.id);
        for (final vacancy in vacancies) {
          _upsert(_vacancies, vacancy, (v) => v.id);
        }
        for (final interview in interviews) {
          _upsert(_interviews, interview, (i) => i.id);
        }
      },
    );
  }

  Future<bool> moveCompanyToTrash(String id) =>
      _setCompanyDeleted(id, DateTime.now());

  Future<bool> restoreCompany(String id) => _setCompanyDeleted(id, null);

  Future<bool> _setCompanyDeleted(String id, DateTime? deletedAt) {
    final Company changed = _companies
        .firstWhere((c) => c.id == id)
        .copyWith(deletedAt: () => deletedAt);
    return _mutate(
      'Переміщення компанії',
      () => _repositories.companies.saveCompany(changed),
      () => _upsert(_companies, changed, (c) => c.id),
    );
  }

  Future<bool> deleteCompanyForever(String id) => _mutate(
    'Видалення компанії',
    () => _repositories.companies.deleteCompany(id),
    () => _companies.removeWhere((c) => c.id == id),
  );

  // ------------------------------------------------------------- співбесіди

  Future<bool> saveInterview(Interview interview) => _mutate(
    'Збереження співбесіди',
    () => _repositories.interviews.saveInterview(interview),
    () => _upsert(_interviews, interview, (i) => i.id),
  );

  Future<bool> deleteInterview(String id) => _mutate(
    'Видалення співбесіди',
    () => _repositories.interviews.deleteInterview(id),
    () => _interviews.removeWhere((i) => i.id == id),
  );

  // ------------------------------------------------------- демонстраційні дані

  /// Наповнює порожній обліковий запис прикладами.
  Future<bool> importDemoData() {
    final JobData data = MockData.seed(DateTime.now());
    return _mutate(
      'Демонстраційні дані',
      () async {
        await Future.wait([
          for (final v in data.vacancies)
            _repositories.vacancies.saveVacancy(v),
          for (final c in data.companies)
            _repositories.companies.saveCompany(c),
          for (final i in data.interviews)
            _repositories.interviews.saveInterview(i),
        ]);
      },
      () {
        _vacancies = List.of(data.vacancies);
        _companies = List.of(data.companies);
        _interviews = List.of(data.interviews);
      },
    );
  }

  static void _upsert<T>(
    List<T> list,
    T item,
    String Function(T) id, {
    bool atStart = false,
  }) {
    final int index = list.indexWhere((e) => id(e) == id(item));
    if (index >= 0) {
      list[index] = item;
    } else {
      list.insert(atStart ? 0 : list.length, item);
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
