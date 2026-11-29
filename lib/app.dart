import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/data/job_repository.dart';
import 'core/services/app_services.dart';
import 'core/state/job_store.dart';
import 'core/state/settings_model.dart';
import 'core/state/vacancy_filter.dart';
import 'core/storage/settings_storage.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';

class KppApp extends StatelessWidget {
  const KppApp({super.key, this.repository, this.storage});

  /// За замовчуванням — дані та налаштування лише в пам'яті.
  final JobRepository? repository;
  final SettingsStorage? storage;

  @override
  Widget build(BuildContext context) {
    final AppServices services = AppServices.of(context);
    final NavigatorObserver? analyticsObserver = services.analytics.observer;

    // Спільний стан розміщено над MaterialApp, тож він доступний усім екранам.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => JobStore(
            repository ?? InMemoryJobRepository(),
            errors: services.errors,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsModel(storage ?? InMemoryStorage()),
        ),
        ChangeNotifierProvider(create: (_) => VacancyFilter()),
      ],
      child: Consumer<SettingsModel>(
        builder: (context, settings, _) => MaterialApp(
          title: 'Job Search',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settings.themeMode,
          initialRoute: AppRoutes.login,
          onGenerateRoute: AppRoutes.onGenerateRoute,
          navigatorObservers: [?analyticsObserver],
        ),
      ),
    );
  }
}
