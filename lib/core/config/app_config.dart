/// Налаштування, що передаються під час збірки через `--dart-define`.
class AppConfig {
  AppConfig._();

  /// Середовище виконання: `development` (dev) або `production` (prod).
  /// Задається файлом конфігурації: `--dart-define-from-file=config/dev.json`
  /// або `config/prod.json` (див. docs/LAB7_SETUP.md). Без параметрів діє dev.
  static const String appEnv =
      String.fromEnvironment('APP_ENV', defaultValue: 'development');

  /// Назва застосунку (вкладка браузера, мітки середовища).
  static const String appName =
      String.fromEnvironment('APP_NAME', defaultValue: 'RenoManager DEV');

  /// Чи виводити діагностичні повідомлення в консоль.
  static const bool enableLogging =
      bool.fromEnvironment('ENABLE_LOGGING', defaultValue: true);

  static bool get isProduction => appEnv == 'production';

  /// DSN проєкту Sentry. Задається так:
  /// `flutter run -d chrome --dart-define=SENTRY_DSN=https://...@sentry.io/...`
  /// У CI значення беруться із захищених змінних (Secrets).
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
