import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/analytics/analytics_service.dart';
import '../services/auth/auth_failure.dart';
import '../services/auth/auth_repository.dart';
import '../services/monitoring/error_reporter.dart';

/// Стан виконання операції автентифікації.
enum OperationStatus { idle, loading, success, failure }

/// Керування станом автентифікації та профілю (Provider + ChangeNotifier).
///
/// Екрани не викликають AuthRepository напряму: вони викликають методи цього
/// класу й відображають [status], [failure] та [user].
class AuthNotifier extends ChangeNotifier {
  AuthNotifier({
    required AuthRepository repository,
    required AnalyticsService analytics,
    required ErrorReporter errors,
  })  : _repository = repository,
        _analytics = analytics,
        _errors = errors {
    _user = repository.currentUser;
    _subscription = repository.userChanges().listen(
      (user) {
        _user = user;
        notifyListeners();
      },
      onError: (Object error, StackTrace stackTrace) =>
          _errors.recordError(error, stackTrace, reason: 'user_changes'),
    );
  }

  final AuthRepository _repository;
  final AnalyticsService _analytics;
  final ErrorReporter _errors;
  StreamSubscription<AppUser?>? _subscription;

  AppUser? _user;
  OperationStatus _status = OperationStatus.idle;
  AuthFailure? _failure;
  bool _disposed = false;

  AppUser? get user => _user;
  OperationStatus get status => _status;
  AuthFailure? get failure => _failure;
  bool get isLoading => _status == OperationStatus.loading;

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }

  /// Скидає результат попередньої операції (під час відкриття нового екрана).
  void resetStatus() {
    if (_status == OperationStatus.idle && _failure == null) return;
    _status = OperationStatus.idle;
    _failure = null;
    notifyListeners();
  }

  /// Виконує операцію зі станами loading → success / failure.
  /// Повертає true у разі успіху. Блокує повторний запуск, поки триває запит.
  Future<bool> _run(String reason, Future<void> Function() action) async {
    if (isLoading) return false;
    _status = OperationStatus.loading;
    _failure = null;
    notifyListeners();
    try {
      await action();
      // Користувач міг змінитися (вхід, реєстрація): не чекаємо події потоку.
      _user = _repository.currentUser;
      _status = OperationStatus.success;
      notifyListeners();
      return true;
    } on AuthFailure catch (failure) {
      _status = OperationStatus.failure;
      _failure = failure;
      notifyListeners();
      return false;
    } catch (error, stackTrace) {
      _errors.recordError(error, stackTrace, reason: reason);
      _status = OperationStatus.failure;
      _failure = AuthFailure.unknown;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signIn({required String email, required String password}) {
    return _run('sign_in', () async {
      await _repository.signIn(email: email, password: password);
      _analytics.logLogin();
    });
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) {
    return _run('sign_up', () async {
      await _repository.signUp(name: name, email: email, password: password);
      _analytics.logSignUp();
    });
  }

  Future<bool> sendPasswordReset({required String email}) {
    return _run('password_reset', () async {
      await _repository.sendPasswordResetEmail(email: email);
      _analytics.logPasswordResetRequested();
    });
  }

  Future<bool> updateProfile({
    required String displayName,
    String? photoUrl,
  }) {
    return _run('update_profile', () async {
      await _repository.updateProfile(
        displayName: displayName,
        photoUrl: photoUrl,
      );
      _analytics.logProfileUpdated(hasPhoto: (photoUrl ?? '').isNotEmpty);
    });
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _run('change_password', () async {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      _analytics.logPasswordChanged();
    });
  }

  Future<void> signOut() async {
    _analytics.logSignOut();
    await _repository.signOut();
  }
}
