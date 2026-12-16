/// Налаштування, що передаються під час збірки через `--dart-define`.
class AppConfig {
  AppConfig._();

  /// DSN проєкту Sentry. Задається так:
  /// `flutter run -d chrome --dart-define=SENTRY_DSN=https://...@sentry.io/...`
  /// Якщо значення порожнє, Sentry вимкнено, а застосунок працює як зазвичай.
  static const String sentryDsn = String.fromEnvironment('SENTRY_DSN');

  static bool get sentryEnabled => sentryDsn.isNotEmpty;

  /// Значення, яким позначено незаповнений файл firebase_options.dart.
  static const String firebasePlaceholder = 'YOUR_API_KEY';

  /// Хмарне сховище файлів Supabase Storage (завантаження фотографій).
  /// Задається під час запуску:
  /// `--dart-define=SUPABASE_URL=https://xxxx.supabase.co`
  /// `--dart-define=SUPABASE_KEY=<публічний (anon / publishable) ключ>`
  /// Без них застосунок працює, але додавання фото вимкнено.
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseKey = String.fromEnvironment('SUPABASE_KEY');
  static const String supabaseBucket = String.fromEnvironment(
    'SUPABASE_BUCKET',
    defaultValue: 'renomanager-photos',
  );

  static bool get storageConfigured =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;
}
