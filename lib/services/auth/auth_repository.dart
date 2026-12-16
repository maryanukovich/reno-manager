import '../../models/app_user.dart';

/// Контракт взаємодії з сервісом автентифікації.
/// Екрани працюють лише з цим класом і нічого не знають про Firebase.
/// Усі методи кидають [AuthFailure] із зрозумілим повідомленням.
abstract class AuthRepository {
  /// Поточний користувач або null, якщо вхід не виконано.
  AppUser? get currentUser;

  /// Події входу та виходу.
  Stream<AppUser?> authStateChanges();

  /// Події входу, виходу та зміни даних профілю.
  Stream<AppUser?> userChanges();

  /// Очікує завершення відновлення збереженого сеансу під час запуску.
  Future<AppUser?> restoreSession();

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<void> signIn({required String email, required String password});

  Future<void> sendPasswordResetEmail({required String email});

  Future<void> signOut();

  /// Оновлює ім’я та URL фотографії профілю (`null` — прибрати фото).
  Future<void> updateProfile({required String displayName, String? photoUrl});

  /// Змінює пароль: спочатку повторно підтверджує особу поточним паролем.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
