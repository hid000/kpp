import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kpp/core/data/data_failure.dart';
import 'package:kpp/core/data/in_memory_repositories.dart';
import 'package:kpp/core/models/company.dart';
import 'package:kpp/core/models/stage.dart';
import 'package:kpp/core/models/vacancy.dart';
import 'package:kpp/core/state/company_editor_view_model.dart';
import 'package:kpp/core/state/save_view_model.dart';
import 'package:kpp/core/state/job_store.dart';
import 'package:kpp/core/state/settings_model.dart';
import 'package:kpp/core/state/vacancy_filter.dart';
import 'package:kpp/core/storage/settings_storage.dart';

void main() {
  late InMemoryRepository repository;
  late JobStore store;

  setUp(() async {
    repository = InMemoryRepository();
    store = JobStore(repository.repositories);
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
      repository.failWith = DataFailure.fromCode('unavailable');
      await store.load();
      expect(store.status, LoadStatus.failed);
      expect(store.loadError, contains('з’єднання'));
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
      expect(await repository.getVacancies(), hasLength(7));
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
      expect(await repository.getInterviews(), hasLength(3));
    });

    test('перейменування компанії оновлює вакансії та співбесіди', () async {
      await store.saveCompany(const Company(id: 'c1', name: 'SoftServe UA'));
      expect(store.vacancyById('v1')!.company, 'SoftServe UA');
      expect(store.interviewById('i2')!.company, 'SoftServe UA');
    });
  });

  group('помилки збереження', () {
    test('невдалий запис не змінює стан і пояснює причину', () async {
      repository.failWith = DataFailure.fromCode('permission-denied');
      final bool ok = await store.moveVacancyToTrash('v1');
      expect(ok, isFalse);
      expect(store.vacancyById('v1'), isNotNull);
      expect(store.actionError, contains('правила Firestore'));
    });

    test('редактор переходить у failure і дозволяє повторити', () async {
      final CompanyEditorViewModel editor = CompanyEditorViewModel(store);
      Future<bool> submit() => editor.submit(
        name: 'Nova',
        city: 'Львів',
        industry: 'ІТ-послуги',
        website: '',
        notes: '',
      );

      repository.failWith = DataFailure.fromCode('unavailable');
      expect(await submit(), isFalse);
      expect(editor.status, SaveStatus.failure);
      expect(editor.error, isNotNull);

      repository.failWith = null;
      expect(await submit(), isTrue);
      expect(editor.status, SaveStatus.success);
      expect(store.companies.where((c) => c.name == 'Nova'), hasLength(1));
    });

    test('зміна користувача перечитує дані', () async {
      final StreamController<String?> users = StreamController<String?>();
      final JobStore bound = JobStore(
        repository.repositories,
        userIds: users.stream,
      );
      users.add('uid-1');
      await pumpEventQueue();
      expect(bound.vacancies, hasLength(6));
      users.add(null);
      await pumpEventQueue();
      expect(bound.vacancies, isEmpty);
      await users.close();
      bound.dispose();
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
