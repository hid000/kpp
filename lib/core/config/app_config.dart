/// Середовище, для якого зібрано застосунок.
enum AppEnvironment { development, production }

/// Параметри середовища. Значення потрапляють у збірку під час компіляції:
/// `--dart-define-from-file=.env.dev` або `.env.prod`.
class AppConfig {
  const AppConfig({
    this.environment = AppEnvironment.production,
    this.appName = 'Job Search',
    this.enableLogging = false,
    this.enableDebugTools = false,
  });

  /// Кидає [ArgumentError], якщо назва середовища невідома: помилка в
  /// конфігурації не повинна непомітно перетворитися на інше середовище.
  factory AppConfig.parse({
    required String environment,
    String appName = 'Job Search',
    bool enableLogging = false,
    bool enableDebugTools = false,
  }) => AppConfig(
    environment: AppEnvironment.values.firstWhere(
      (e) => e.name == environment,
      orElse: () => throw ArgumentError.value(
        environment,
        'APP_ENV',
        'Очікується development або production',
      ),
    ),
    appName: appName,
    enableLogging: enableLogging,
    enableDebugTools: enableDebugTools,
  );

  /// Конфігурація поточної збірки. Без файлу середовища — безпечні
  /// значення production.
  static AppConfig fromEnvironment() => AppConfig.parse(
    environment: const String.fromEnvironment(
      'APP_ENV',
      defaultValue: 'production',
    ),
    appName: const String.fromEnvironment(
      'APP_NAME',
      defaultValue: 'Job Search',
    ),
    enableLogging: const bool.fromEnvironment('ENABLE_LOGGING'),
    enableDebugTools: const bool.fromEnvironment('ENABLE_DEBUG_TOOLS'),
  );

  final AppEnvironment environment;

  /// Назва у заголовку вкладки браузера та на екрані входу.
  final String appName;

  /// Журнал переходів між екранами та помилок у консолі браузера.
  final bool enableLogging;

  /// Інструменти розробника, зокрема генерація тестової помилки.
  final bool enableDebugTools;

  bool get isProduction => environment == AppEnvironment.production;
}
