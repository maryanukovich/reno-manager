/// Операція автентифікації, під час якої сталася помилка.
enum AuthAction { signIn, signUp, resetPassword, changePassword, updateProfile }

enum AuthFailureCode {
  invalidEmail,
  userDisabled,
  userNotFound,
  wrongCredentials,
  wrongCurrentPassword,
  emailInUse,
  weakPassword,
  tooManyRequests,
  network,
  requiresRecentLogin,
  notSignedIn,
  unsupported,
  unknown,
}

/// Помилка автентифікації із зрозумілим користувачу повідомленням.
/// Технічний текст винятку Firebase користувачу не показується.
class AuthFailure implements Exception {
  const AuthFailure(this.code, this.message);

  final AuthFailureCode code;
  final String message;

  bool get requiresRecentLogin => code == AuthFailureCode.requiresRecentLogin;

  static const AuthFailure _wrongCredentials = AuthFailure(
    AuthFailureCode.wrongCredentials,
    'Не вдалося увійти. Перевірте електронну пошту і пароль.',
  );

  static const AuthFailure unknown = AuthFailure(
    AuthFailureCode.unknown,
    'Сталася неочікувана помилка. Спробуйте ще раз.',
  );

  /// Перетворює код `FirebaseAuthException.code` на зрозумілу помилку.
  factory AuthFailure.fromFirebaseCode(
    String code, {
    AuthAction action = AuthAction.signIn,
  }) {
    switch (code) {
      case 'invalid-email':
        return const AuthFailure(
          AuthFailureCode.invalidEmail,
          'Некоректна адреса електронної пошти.',
        );
      case 'user-disabled':
        return const AuthFailure(
          AuthFailureCode.userDisabled,
          'Цей обліковий запис заблоковано.',
        );
      case 'user-not-found':
        if (action == AuthAction.resetPassword) {
          return const AuthFailure(
            AuthFailureCode.userNotFound,
            'Користувача з такою електронною поштою не знайдено.',
          );
        }
        return _wrongCredentials;
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        if (action == AuthAction.changePassword) {
          return const AuthFailure(
            AuthFailureCode.wrongCurrentPassword,
            'Поточний пароль введено неправильно.',
          );
        }
        return _wrongCredentials;
      case 'email-already-in-use':
        return const AuthFailure(
          AuthFailureCode.emailInUse,
          'Обліковий запис із такою електронною поштою вже існує.',
        );
      case 'weak-password':
        return const AuthFailure(
          AuthFailureCode.weakPassword,
          'Пароль занадто слабкий. Використайте щонайменше 8 символів, літери та цифри.',
        );
      case 'too-many-requests':
        return const AuthFailure(
          AuthFailureCode.tooManyRequests,
          'Забагато спроб. Зачекайте трохи й спробуйте ще раз.',
        );
      case 'network-request-failed':
        return const AuthFailure(
          AuthFailureCode.network,
          'Немає з’єднання з мережею. Перевірте інтернет і спробуйте ще раз.',
        );
      case 'requires-recent-login':
        return const AuthFailure(
          AuthFailureCode.requiresRecentLogin,
          'З міркувань безпеки потрібно повторно увійти в обліковий запис. '
          'Вийдіть, увійдіть знову й повторіть зміну пароля.',
        );
      case 'operation-not-allowed':
        return const AuthFailure(
          AuthFailureCode.unsupported,
          'Вхід за електронною поштою і паролем не ввімкнено в Firebase.',
        );
      default:
        return unknown;
    }
  }

  @override
  String toString() => message;
}
