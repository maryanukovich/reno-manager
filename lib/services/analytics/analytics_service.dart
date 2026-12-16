import 'package:flutter/widgets.dart';

/// Контракт аналітики застосунку. Методи не кидають винятків і не блокують UI.
abstract class AnalyticsService {
  /// Спостерігачі навігації для автоматичного обліку переглядів екранів.
  List<NavigatorObserver> get navigatorObservers;

  void setUserId(String? uid);
  void logLogin();
  void logSignUp();
  void logPasswordResetRequested();
  void logPasswordChanged();
  void logProfileUpdated({required bool hasPhoto});
  void logSignOut();
}

/// Реалізація без побічних ефектів (тести, режим без Firebase).
class NoopAnalyticsService implements AnalyticsService {
  const NoopAnalyticsService();

  @override
  List<NavigatorObserver> get navigatorObservers => const [];
  @override
  void setUserId(String? uid) {}
  @override
  void logLogin() {}
  @override
  void logSignUp() {}
  @override
  void logPasswordResetRequested() {}
  @override
  void logPasswordChanged() {}
  @override
  void logProfileUpdated({required bool hasPhoto}) {}
  @override
  void logSignOut() {}
}
