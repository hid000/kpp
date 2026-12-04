import 'package:flutter/widgets.dart';

import '../auth/auth_repository.dart';
import '../config/app_config.dart';
import '../files/file_storage.dart';
import '../files/picked_file.dart';
import 'analytics_service.dart';
import 'error_reporter.dart';

/// Надає екранам сервіси застосунку. У тестах підставляються підробки.
class AppServices extends InheritedWidget {
  const AppServices({
    super.key,
    required this.auth,
    required this.analytics,
    required this.errors,
    this.config = const AppConfig(),
    this.files = const DisabledFileStorage(),
    this.pickFile = pickDeviceFile,
    required super.child,
  });

  final AuthRepository auth;
  final AnalyticsService analytics;
  final ErrorReporter errors;
  final AppConfig config;
  final FileStorage files;
  final FilePickerFunction pickFile;

  static AppServices of(BuildContext context) {
    final AppServices? services = context
        .dependOnInheritedWidgetOfExactType<AppServices>();
    assert(services != null, 'AppServices не знайдено вище в дереві віджетів');
    return services!;
  }

  @override
  bool updateShouldNotify(AppServices oldWidget) =>
      auth != oldWidget.auth ||
      analytics != oldWidget.analytics ||
      errors != oldWidget.errors ||
      files != oldWidget.files ||
      config != oldWidget.config;
}
