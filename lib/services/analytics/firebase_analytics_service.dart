import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';

import 'analytics_service.dart';
import '../../core/config/app_logger.dart';

/// Firebase Analytics: події входу, реєстрації, змін профілю та перегляди екранів.
class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService({FirebaseAnalytics? analytics})
      : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;

  /// Помилка аналітики не повинна ламати роботу застосунку.
  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      appLog('Analytics error: $error');
    }
  }

  @override
  List<NavigatorObserver> get navigatorObservers =>
      [FirebaseAnalyticsObserver(analytics: _analytics)];

  @override
  void setUserId(String? uid) {
    _safe(() => _analytics.setUserId(id: uid));
  }

  @override
  void logLogin() {
    _safe(() => _analytics.logLogin(loginMethod: 'email'));
  }

  @override
  void logSignUp() {
    _safe(() => _analytics.logSignUp(signUpMethod: 'email'));
  }

  @override
  void logPasswordResetRequested() {
    _safe(() => _analytics.logEvent(name: 'password_reset_requested'));
  }

  @override
  void logPasswordChanged() {
    _safe(() => _analytics.logEvent(name: 'password_changed'));
  }

  @override
  void logProfileUpdated({required bool hasPhoto}) {
    _safe(() => _analytics.logEvent(
          name: 'profile_updated',
          parameters: {'has_photo': hasPhoto ? 1 : 0},
        ));
  }

  @override
  void logSignOut() {
    _safe(() => _analytics.logEvent(name: 'sign_out'));
  }
}
