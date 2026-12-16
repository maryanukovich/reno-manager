import 'package:sentry_flutter/sentry_flutter.dart';

import '../../core/config/app_config.dart';

/// Контракт звітування про помилки. Firebase Crashlytics не підтримує Web,
/// тому для вебзастосунку використано Sentry.
abstract class ErrorReporter {
  bool get isEnabled;

  Future<void> recordError(Object error, StackTrace stackTrace, {String? reason});
}

class SentryErrorReporter implements ErrorReporter {
  const SentryErrorReporter();

  @override
  bool get isEnabled => AppConfig.sentryEnabled;

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
  }) async {
    if (!isEnabled) return;
    if (reason != null) {
      await Sentry.addBreadcrumb(
        Breadcrumb(message: reason, category: 'reno_manager'),
      );
    }
    await Sentry.captureException(error, stackTrace: stackTrace);
  }
}

/// Реалізація без відправлення (тести).
class NoopErrorReporter implements ErrorReporter {
  const NoopErrorReporter();

  @override
  bool get isEnabled => false;

  @override
  Future<void> recordError(
    Object error,
    StackTrace stackTrace, {
    String? reason,
  }) async {}
}
