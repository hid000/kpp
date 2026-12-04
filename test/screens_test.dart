import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:typed_data';

import 'package:kpp/app.dart';
import 'package:kpp/core/data/data_failure.dart';
import 'package:kpp/core/data/in_memory_repositories.dart';
import 'package:kpp/core/data/repositories.dart';
import 'package:kpp/core/files/file_storage.dart';
import 'package:kpp/core/files/picked_file.dart';
import 'package:kpp/core/services/analytics_service.dart';
import 'package:kpp/core/services/app_services.dart';
import 'package:kpp/core/services/error_reporter.dart';
import 'package:kpp/routes/app_routes.dart';

import 'fakes/fake_auth_repository.dart';

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(1600, 1200),
  InMemoryRepository? repository,
}) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester
      .pumpWidget(
        AppServices(
          auth: FakeAuthRepository(signedIn: true),
          analytics: const NoopAnalyticsService(),
          errors: const NoopErrorReporter(),
          files: MemoryFileStorage(),
          pickFile: (_) async =>
              PickedFile(name: 'resume.pdf', bytes: Uint8List(2048)),
          child: KppApp(repositories: repository?.repositories),
        ),
      )
      .then((_) => tester.pumpAndSettle());
}

Future<void> _open(
  WidgetTester tester,
  String route, [
  Object? arguments,
]) async {
  tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .pushNamed(route, arguments: arguments);
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  final Map<String, Object?> routes = {
    AppRoutes.home: null,
    AppRoutes.vacancies: null,
    AppRoutes.vacancyDetails: 'v1',
    AppRoutes.vacancyForm: 'v1',
    AppRoutes.companies: null,
    AppRoutes.companyDetails: 'c1',
    AppRoutes.companyForm: null,
    AppRoutes.interviews: null,
    AppRoutes.interviewDetails: 'i1',
    AppRoutes.interviewForm: (id: 'i1', vacancyId: null),
    AppRoutes.trash: null,
    AppRoutes.profile: null,
  };

  for (final (name, size) in [
    ('широкому', const Size(1600, 1000)),
    ('середньому', const Size(900, 900)),
    ('вузькому', const Size(390, 844)),
  ]) {
    testWidgets('усі екрани малюються без помилок на $name екрані', (
      tester,
    ) async {
      await _pump(tester, size: size);
      for (final MapEntry(:key, :value) in routes.entries) {
        await _open(tester, key, value);
        expect(tester.takeException(), isNull, reason: key);
      }
    });
  }

  testWidgets('створення вакансії додає її до списку', (tester) async {
    await _pump(tester);
    await _open(tester, AppRoutes.vacancies);
    await _tap(tester, find.text('Додати вакансію'));

    await _tap(tester, find.text('Зберегти'));
    expect(find.text('Введіть посаду'), findsOneWidget);
    expect(find.text('Оберіть компанію'), findsOneWidget);

    await tester.enterText(_field('Посада *'), 'Dart Developer');
    await _tap(tester, find.text('Компанія *'));
    await _tap(tester, find.text('EPAM').last);
    await _tap(tester, find.text('Зберегти'));

    expect(find.text('Dart Developer'), findsOneWidget);
    expect(find.text('Показано 7 з 7'), findsOneWidget);
  });

  testWidgets('редагування вакансії зберігає нову назву', (tester) async {
    await _pump(tester);
    await _open(tester, AppRoutes.vacancies);
    await _tap(tester, find.text('Junior Flutter Developer'));
    await _tap(tester, find.text('Редагувати'));
    await tester.enterText(_field('Посада *'), 'Middle Flutter Developer');
    await _tap(tester, find.text('Зберегти'));
    expect(find.text('Middle Flutter Developer'), findsWidgets);
  });

  testWidgets('пошук фільтрує список вакансій', (tester) async {
    await _pump(tester);
    await _open(tester, AppRoutes.vacancies);
    await tester.enterText(_field('Пошук'), 'epam');
    await tester.pumpAndSettle();
    expect(find.text('Показано 1 з 6'), findsOneWidget);
  });

  testWidgets('видалена вакансія відновлюється з Кошика', (tester) async {
    await _pump(tester);
    await _open(tester, AppRoutes.vacancies);
    await _tap(tester, find.byTooltip('Видалити').first);
    await _tap(tester, find.text('У Кошик'));
    expect(find.text('Показано 5 з 5'), findsOneWidget);

    await _tap(tester, find.text('Кошик'));
    await _tap(tester, find.byTooltip('Відновити'));
    expect(find.text('Кошик порожній'), findsOneWidget);
    await _tap(tester, find.byTooltip('Назад'));
    expect(find.text('Показано 6 з 6'), findsOneWidget);
  });

  testWidgets('нова компанія з’являється у списку, дубль не зберігається', (
    tester,
  ) async {
    await _pump(tester);
    await _open(tester, AppRoutes.companies);
    await _tap(tester, find.text('Додати компанію'));
    await tester.enterText(_field('Назва *'), 'EPAM');
    await _tap(tester, find.text('Зберегти'));
    expect(find.text('Компанія з такою назвою вже є'), findsOneWidget);

    await tester.enterText(_field('Назва *'), 'Avenga');
    await _tap(tester, find.text('Зберегти'));
    expect(find.text('Avenga'), findsOneWidget);
  });

  testWidgets('співбесіду можна видалити', (tester) async {
    await _pump(tester);
    await _open(tester, AppRoutes.interviews);
    expect(find.text('HR-співбесіда'), findsOneWidget);
    await _tap(tester, find.byTooltip('Видалити').first);
    await _tap(tester, find.widgetWithText(TextButton, 'Видалити'));
    expect(find.text('HR-співбесіда'), findsNothing);
  });

  testWidgets('темна тема перемикається з профілю', (tester) async {
    await _pump(tester);
    await _open(tester, AppRoutes.profile);
    await _tap(tester, find.byType(SwitchListTile));
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets('файл прикріплюється до вакансії', (tester) async {
    await _pump(tester);
    await _open(tester, AppRoutes.vacancyDetails, 'v1');
    await _tap(tester, find.text('Завантажити файл'));
    expect(find.text('resume.pdf'), findsOneWidget);
  });

  testWidgets('помилка збереження лишає форму відкритою', (tester) async {
    final InMemoryRepository repository = InMemoryRepository();
    await _pump(tester, repository: repository);
    await _open(tester, AppRoutes.vacancyForm, 'v1');
    repository.failWith = DataFailure.fromCode('unavailable');
    await _tap(tester, find.text('Зберегти'));
    expect(find.textContaining('Немає з’єднання'), findsOneWidget);
    expect(find.text('Редагування вакансії'), findsWidgets);
  });

  testWidgets('порожній обліковий запис пропонує приклади', (tester) async {
    final InMemoryRepository repository = InMemoryRepository(
      initial: const JobData(),
    );
    await _pump(tester, repository: repository);
    await _tap(tester, find.text('Додати приклади'));
    expect(find.text('Додати приклади'), findsNothing);
    expect(await repository.getVacancies(), hasLength(6));
  });
}
