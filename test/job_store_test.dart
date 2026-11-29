import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kpp/core/data/job_repository.dart';
import 'package:kpp/core/models/company.dart';
import 'package:kpp/core/models/stage.dart';
import 'package:kpp/core/models/vacancy.dart';
import 'package:kpp/core/state/job_store.dart';
import 'package:kpp/core/state/settings_model.dart';
import 'package:kpp/core/state/vacancy_filter.dart';
import 'package:kpp/core/storage/settings_storage.dart';

class _FailingRepository implements JobRepository {
  @override
  Future<JobData> load() async => throw StateError('немає зв’язку');

  @override
  Future<void> save(JobData data) async {}
}

void main() {
  late InMemoryJobRepository repository;
  late JobStore store;

  setUp(() async {
    repository = InMemoryJobRepository();
    store = JobStore(repository);
    await store.load();
  });

  group('JobStore', () {
    test('завантажує списки', () {
      expect(store.status, LoadStatus.ready);
      expect(store.vacancies, hasLength(6));
      expect(store.companies, hasLength(6));
      expect(store.upcomingInterviews, hasLength(3));
      expect(store.pastInterviews, hasLength(1));
    });

    test('помилка завантаження переводить у стан failed', () async {
      final JobStore broken = JobStore(_FailingRepository());
      await broken.load();
      expect(broken.status, LoadStatus.failed);
    });

    test('створення вакансії сповіщає слухачів і зберігає дані', () async {
      int notifications = 0;
      store.addListener(() => notifications++);
      await store.saveVacancy(
        const Vacancy(
          id: 'new',
          title: 'Dart Developer',
          company: 'EPAM',
          stage: Stage.saved,
        ),
      );
      expect(notifications, 1);
      expect(store.vacancies.first.title, 'Dart Developer');
      expect((await repository.load()).vacancies, hasLength(7));
    });

    test('зміна етапу фіксується в історії та воронці', () async {
      await store.setStage('v1', Stage.offer);
      expect(store.vacancyById('v1')!.history, contains(Stage.offer));
      expect(store.funnel[Stage.offer], 2);
    });

    test('Кошик ховає вакансію зі співбесідами та відновлює її', () async {
      await store.moveVacancyToTrash('v1');
      expect(store.vacancyById('v1'), isNull);
      expect(store.interviews.any((i) => i.vacancyId == 'v1'), isFalse);
      expect(store.trashedVacancies, hasLength(1));

      await store.restoreVacancy('v1');
      expect(store.vacancyById('v1'), isNotNull);
      expect(store.interviews.any((i) => i.vacancyId == 'v1'), isTrue);
    });

    test('остаточне видалення прибирає і співбесіди', () async {
      await store.moveVacancyToTrash('v1');
      await store.deleteVacancyForever('v1');
      expect(store.trashedVacancies, isEmpty);
      expect((await repository.load()).interviews, hasLength(3));
    });

    test('перейменування компанії оновлює вакансії та співбесіди', () async {
      await store.saveCompany(const Company(id: 'c1', name: 'SoftServe UA'));
      expect(store.vacancyById('v1')!.company, 'SoftServe UA');
      expect(store.interviewById('i2')!.company, 'SoftServe UA');
    });
  });

  group('VacancyFilter', () {
    test('шукає, фільтрує за етапом і сортує', () {
      final VacancyFilter filter = VacancyFilter()..query = 'developer';
      expect(filter.apply(store.vacancies, VacancySort.newest).first.id, 'v1');

      filter.stage = Stage.offer;
      expect(filter.apply(store.vacancies, VacancySort.title).single.id, 'v4');

      filter
        ..query = ''
        ..stage = null;
      expect(
        filter.apply(store.vacancies, VacancySort.company).first.company,
        'Ciklum',
      );
    });
  });

  group('SettingsModel', () {
    test('зберігає налаштування у сховищі', () async {
      final InMemoryStorage storage = InMemoryStorage();
      final SettingsModel settings = SettingsModel(storage);
      await settings.setDarkTheme(true);
      await settings.setDesiredPosition(' Flutter Developer ');
      await settings.setVacancySort(VacancySort.title);

      // Нова модель на тому самому сховищі імітує перезапуск.
      final SettingsModel restored = SettingsModel(storage);
      expect(restored.themeMode, ThemeMode.dark);
      expect(restored.desiredPosition, 'Flutter Developer');
      expect(restored.vacancySort, VacancySort.title);
    });
  });
}
