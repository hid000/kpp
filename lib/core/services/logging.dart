import 'package:flutter/widgets.dart';

import 'error_reporter.dart';

void _console(String message) => debugPrint(message);

/// Записує в консоль переходи між екранами (вмикається `ENABLE_LOGGING`).
class LoggingNavigatorObserver extends NavigatorObserver {
  LoggingNavigatorObserver([this.log = _console]);

  final void Function(String message) log;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      log('[nav] відкрито ${route.settings.name}');

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      log('[nav] закрито ${route.settings.name}');
}

/// Дублює звіти про помилки в консоль і передає їх далі.
class LoggingErrorReporter implements ErrorReporter {
  LoggingErrorReporter(this.inner, [this.log = _console]);

  final ErrorReporter inner;
  final void Function(String message) log;

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
  }) {
    log('[error] ${reason ?? 'без опису'}: $error');
    return inner.recordError(error, stackTrace, reason: reason);
  }
}
