import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/data/in_memory_repositories.dart';
import 'core/data/repositories.dart';
import 'core/services/app_services.dart';
import 'core/services/logging.dart';
import 'core/state/job_store.dart';
import 'core/state/settings_model.dart';
import 'core/state/vacancy_filter.dart';
import 'core/storage/settings_storage.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';

class KppApp extends StatelessWidget {
  const KppApp({super.key, this.repositories, this.storage});

  /// За замовчуванням — дані та налаштування лише в пам'яті.
  final Repositories? repositories;
  final SettingsStorage? storage;

  @override
  Widget build(BuildContext context) {
    final AppServices services = AppServices.of(context);
    final NavigatorObserver? analyticsObserver = services.analytics.observer;
    final AppConfig config = services.config;

    // Спільний стан розміщено над MaterialApp, тож він доступний усім екранам.
    return MultiProvider(
      providers: [
        Provider<Repositories>(
          create: (_) => repositories ?? InMemoryRepository().repositories,
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (context) => JobStore(
            context.read<Repositories>(),
            errors: services.errors,
            files: services.files,
            userIds: services.auth.userChanges().map((user) => user?.uid),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => SettingsModel(storage ?? InMemoryStorage()),
        ),
        ChangeNotifierProvider(create: (_) => VacancyFilter()),
      ],
      child: Consumer<SettingsModel>(
        builder: (context, settings, _) => MaterialApp(
          title: config.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: settings.themeMode,
          initialRoute: AppRoutes.login,
          onGenerateRoute: AppRoutes.onGenerateRoute,
          navigatorObservers: [
            ?analyticsObserver,
            if (config.enableLogging) LoggingNavigatorObserver(),
          ],
          // Стрічка в кутку не дає сплутати тестову збірку з робочою.
          builder: config.isProduction
              ? null
              : (context, child) => Banner(
                  message: 'DEV',
                  location: BannerLocation.topEnd,
                  child: child,
                ),
        ),
      ),
    );
  }
}
