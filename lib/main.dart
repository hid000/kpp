import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/auth/auth_repository.dart';
import 'core/config/app_config.dart';
import 'core/data/firestore_repositories.dart';
import 'core/files/supabase_file_storage.dart';
import 'core/services/analytics_service.dart';
import 'core/services/app_services.dart';
import 'core/services/error_reporter.dart';
import 'core/services/logging.dart';
import 'core/storage/settings_storage.dart';
import 'firebase_options.dart';

/// DSN проєкту Sentry; передається під час запуску:
/// `flutter run -d chrome --dart-define=SENTRY_DSN=https://...`
/// Без DSN Sentry вимкнено.
const String _sentryDsn = String.fromEnvironment('SENTRY_DSN');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final AppConfig config = AppConfig.fromEnvironment();
  const ErrorReporter sentry = SentryErrorReporter();
  final ErrorReporter errors = config.enableLogging
      ? LoggingErrorReporter(sentry)
      : sentry;
  if (config.enableLogging) {
    debugPrint('[config] ${config.appName}: ${config.environment.name}');
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Налаштування читаються до запуску, щоб одразу показати обрану тему.
  final SharedPreferences preferences = await SharedPreferences.getInstance();

  // SentryFlutter.init підключає FlutterError.onError та
  // PlatformDispatcher.instance.onError і запускає застосунок.
  await SentryFlutter.init(
    (options) {
      options.dsn = _sentryDsn;
      options.environment = config.environment.name;
      options.tracesSampleRate = 0;
    },
    appRunner: () => runApp(
      AppServices(
        auth: FirebaseAuthRepository(),
        analytics: FirebaseAnalyticsService(),
        errors: errors,
        config: config,
        files: SupabaseFileStorage.fromEnvironment(),
        child: KppApp(
          repositories: firestoreRepositories(
            FirebaseFirestore.instance,
            () => FirebaseAuth.instance.currentUser?.uid,
          ),
          storage: SharedPrefsStorage(preferences),
        ),
      ),
    ),
  );
}
