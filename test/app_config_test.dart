import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kpp/app.dart';
import 'package:kpp/core/config/app_config.dart';
import 'package:kpp/core/services/analytics_service.dart';
import 'package:kpp/core/services/app_services.dart';
import 'package:kpp/core/services/error_reporter.dart';
import 'package:kpp/core/services/logging.dart';
import 'package:kpp/routes/app_routes.dart';

import 'fakes/fake_auth_repository.dart';

Map<String, String> _envFile(String path) => {
  for (final line in File(path).readAsLinesSync())
    if (line.contains('='))
      line.split('=').first: line.split('=').last.replaceAll('"', ''),
};

AppConfig _fromFile(String path) {
  final Map<String, String> values = _envFile(path);
  return AppConfig.parse(
    environment: values['APP_ENV']!,
    appName: values['APP_NAME']!,
    enableLogging: values['ENABLE_LOGGING'] == 'true',
    enableDebugTools: values['ENABLE_DEBUG_TOOLS'] == 'true',
  );
}

Future<void> _openProfile(WidgetTester tester, AppConfig config) async {
  tester.view
    ..physicalSize = const Size(1600, 1400)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    AppServices(
      auth: FakeAuthRepository(signedIn: true),
      analytics: const NoopAnalyticsService(),
      errors: const NoopErrorReporter(),
      config: config,
      child: const KppApp(),
    ),
  );
  await tester.pumpAndSettle();
  tester
      .state<NavigatorState>(find.byType(Navigator).first)
      .pushNamed(AppRoutes.profile);
  await tester.pumpAndSettle();
}

void main() {
  test('файли середовищ мають однакові параметри з різними значеннями', () {
    expect(_envFile('.env.dev').keys, _envFile('.env.prod').keys);
    final AppConfig dev = _fromFile('.env.dev');
    final AppConfig prod = _fromFile('.env.prod');
    expect(dev.environment, AppEnvironment.development);
    expect(prod.environment, AppEnvironment.production);
    expect(dev.appName, isNot(prod.appName));
    expect(prod.enableDebugTools, isFalse);
    expect(prod.enableLogging, isFalse);
  });

  test('невідома назва середовища відхиляється', () {
    expect(() => AppConfig.parse(environment: 'prd'), throwsArgumentError);
  });

  test('без параметрів збірки — production без інструментів розробника', () {
    final AppConfig config = AppConfig.fromEnvironment();
    expect(config.isProduction, isTrue);
    expect(config.enableDebugTools, isFalse);
  });

  testWidgets('dev: стрічка DEV, назва та тестова помилка', (tester) async {
    await _openProfile(tester, _fromFile('.env.dev'));
    expect(find.byType(Banner), findsOneWidget);
    expect(find.text('Згенерувати тестову помилку'), findsOneWidget);
    expect(find.text('development'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
      'Job Search Dev',
    );
  });

  testWidgets('prod: без стрічки та інструментів розробника', (tester) async {
    await _openProfile(tester, _fromFile('.env.prod'));
    expect(find.byType(Banner), findsNothing);
    expect(find.text('Згенерувати тестову помилку'), findsNothing);
    expect(find.text('production'), findsOneWidget);
  });

  test('журнал помилок передає звіт далі', () async {
    final List<String> lines = [];
    await LoggingErrorReporter(
      const NoopErrorReporter(),
      lines.add,
    ).recordError('збій', StackTrace.empty, reason: 'Перевірка');
    expect(lines.single, '[error] Перевірка: збій');
  });
}
