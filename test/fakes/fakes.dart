import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:reno_manager/models/app_user.dart';
import 'package:reno_manager/services/analytics/analytics_service.dart';
import 'package:reno_manager/services/auth/auth_failure.dart';
import 'package:reno_manager/services/auth/auth_repository.dart';

/// Репозиторій автентифікації в пам’яті для тестів (без Firebase).
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    AppUser? signedIn,
    Map<String, String>? accounts,
    this.delay = Duration.zero,
  })  : _user = signedIn,
        accounts = accounts ?? {'mariana@example.com': 'Password1'};

  static const AppUser mariana = AppUser(
    uid: 'uid-1',
    email: 'mariana@example.com',
    displayName: 'Мар’яна',
  );

  final Map<String, String> accounts;
  final Duration delay;
  bool simulateRecentLoginRequired = false;
  final List<String> calls = [];

  AppUser? _user;
  final StreamController<AppUser?> _controller =
      StreamController<AppUser?>.broadcast();

  void _emit(AppUser? user) {
    _user = user;
    _controller.add(user);
  }

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  Stream<AppUser?> userChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  Future<AppUser?> restoreSession() async => _user;

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    calls.add('signUp');
    await Future<void>.delayed(delay);
    if (accounts.containsKey(email.trim())) {
      throw AuthFailure.fromFirebaseCode(
        'email-already-in-use',
        action: AuthAction.signUp,
      );
    }
    accounts[email.trim()] = password;
    _emit(AppUser(uid: 'uid-new', email: email.trim(), displayName: name.trim()));
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    calls.add('signIn');
    await Future<void>.delayed(delay);
    if (accounts[email.trim()] != password) {
      throw AuthFailure.fromFirebaseCode('invalid-credential');
    }
    _emit(email.trim() == mariana.email
        ? mariana
        : AppUser(uid: 'uid-x', email: email.trim()));
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    calls.add('reset');
    await Future<void>.delayed(delay);
    if (!accounts.containsKey(email.trim())) {
      throw AuthFailure.fromFirebaseCode(
        'user-not-found',
        action: AuthAction.resetPassword,
      );
    }
  }

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    _emit(null);
  }

  @override
  Future<void> updateProfile({
    required String displayName,
    String? photoUrl,
  }) async {
    calls.add('updateProfile');
    await Future<void>.delayed(delay);
    final user = _user!;
    _emit(AppUser(
      uid: user.uid,
      email: user.email,
      displayName: displayName.trim(),
      photoUrl: photoUrl,
    ));
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    calls.add('changePassword');
    await Future<void>.delayed(delay);
    if (simulateRecentLoginRequired) {
      throw AuthFailure.fromFirebaseCode('requires-recent-login');
    }
    final email = _user!.email;
    if (accounts[email] != currentPassword) {
      throw AuthFailure.fromFirebaseCode(
        'wrong-password',
        action: AuthAction.changePassword,
      );
    }
    accounts[email] = newPassword;
  }
}

/// Аналітика, що запам’ятовує події для перевірки в тестах.
class RecordingAnalyticsService extends NoopAnalyticsService {
  RecordingAnalyticsService();

  final List<String> events = [];

  @override
  List<NavigatorObserver> get navigatorObservers => const [];

  @override
  void logLogin() => events.add('login');
  @override
  void logSignUp() => events.add('sign_up');
  @override
  void logPasswordResetRequested() => events.add('password_reset_requested');
  @override
  void logPasswordChanged() => events.add('password_changed');
  @override
  void logProfileUpdated({required bool hasPhoto}) => events.add('profile_updated');
  @override
  void logSignOut() => events.add('sign_out');
}
