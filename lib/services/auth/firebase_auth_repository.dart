import 'package:firebase_auth/firebase_auth.dart';

import '../../models/app_user.dart';
import 'auth_failure.dart';
import 'auth_repository.dart';

/// Реалізація [AuthRepository] на основі Firebase Authentication.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  static AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }

  /// Виконує [body] і перетворює [FirebaseAuthException] на [AuthFailure].
  Future<T> _guard<T>(AuthAction action, Future<T> Function() body) async {
    try {
      return await body();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure.fromFirebaseCode(e.code, action: action);
    }
  }

  User _requireUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure(
        AuthFailureCode.notSignedIn,
        'Сеанс завершено. Увійдіть в обліковий запис ще раз.',
      );
    }
    return user;
  }

  @override
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  @override
  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map(_toAppUser);

  @override
  Stream<AppUser?> userChanges() => _auth.userChanges().map(_toAppUser);

  @override
  Future<AppUser?> restoreSession() async {
    // На вебі Firebase відновлює сеанс асинхронно: перша подія потоку
    // містить уже відновленого користувача (або null).
    final user = await _auth.authStateChanges().first;
    return _toAppUser(user);
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) {
    return _guard(AuthAction.signUp, () async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        await user.updateDisplayName(name.trim());
        await user.reload();
      }
    });
  }

  @override
  Future<void> signIn({required String email, required String password}) {
    return _guard(AuthAction.signIn, () async {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    });
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) {
    return _guard(AuthAction.resetPassword, () {
      return _auth.sendPasswordResetEmail(email: email.trim());
    });
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> updateProfile({
    required String displayName,
    String? photoUrl,
  }) {
    return _guard(AuthAction.updateProfile, () async {
      final user = _requireUser();
      final name = displayName.trim();
      if (name != (user.displayName ?? '')) {
        await user.updateDisplayName(name);
      }
      if (photoUrl != user.photoURL) {
        await user.updatePhotoURL(photoUrl);
      }
      await user.reload();
    });
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _guard(AuthAction.changePassword, () async {
      final user = _requireUser();
      final email = user.email;
      final hasPasswordLogin =
          user.providerData.any((info) => info.providerId == 'password');
      if (email == null || !hasPasswordLogin) {
        throw const AuthFailure(
          AuthFailureCode.unsupported,
          'Для цього облікового запису зміна пароля недоступна.',
        );
      }
      // Повторне підтвердження особи: перевіряє поточний пароль і запобігає
      // помилці requires-recent-login під час зміни пароля.
      final credential = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    });
  }
}
