import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/navigation/app_routes.dart';
import 'data/firestore/firestore_backend.dart';
import 'data/settings_repository.dart';
import 'data/storage/supabase_storage_repository.dart';
import 'firebase_options.dart';
import 'screens/setup/firebase_setup_screen.dart';
import 'services/analytics/firebase_analytics_service.dart';
import 'services/auth/firebase_auth_repository.dart';
import 'services/monitoring/error_reporter.dart';

/// Точка входу. Sentry перехоплює необроблені помилки Flutter і Dart
/// (FlutterError.onError та PlatformDispatcher.onError налаштовуються SDK).
/// Якщо DSN не задано, Sentry вимкнено, а застосунок запускається як завжди.
Future<void> main() async {
  await SentryFlutter.init(
    (options) {
      options.dsn = AppConfig.sentryDsn;
      options.environment = kReleaseMode ? 'production' : 'development';
    },
    appRunner: _startApp,
  );
}

Future<void> _startApp() async {
  WidgetsFlutterBinding.ensureInitialized();

  final options = DefaultFirebaseOptions.currentPlatform;
  if (options.apiKey == AppConfig.firebasePlaceholder) {
    runApp(const FirebaseSetupApp());
    return;
  }

  await Firebase.initializeApp(options: options);
  // Офлайн-режим: Firestore зберігає дані й невідправлені зміни на пристрої та
  // синхронізує їх, коли з’являється зв’язок.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  final auth = FirebaseAuthRepository();
  // Відновлення збереженого сеансу: якщо користувач уже входив, відкриваємо
  // головну сторінку без повторного введення пароля.
  final user = await auth.restoreSession();

  // Локальне сховище (SharedPreferences) лишається для налаштувань інтерфейсу.
  final prefs = await SharedPreferences.getInstance();

  runApp(
    RenoManagerApp(
      auth: auth,
      analytics: FirebaseAnalyticsService(),
      errors: const SentryErrorReporter(),
      // Дані ремонту синхронізуються з Cloud Firestore.
      backendFactory: FirestoreBackendFactory().backendFor,
      settingsRepository: LocalSettingsRepository(prefs),
      // Фотографії зберігаються в Supabase Storage (якщо задано ключі запуску).
      fileStorage: AppConfig.storageConfigured
          ? SupabaseStorageRepository(
              projectUrl: AppConfig.supabaseUrl,
              apiKey: AppConfig.supabaseKey,
              bucket: AppConfig.supabaseBucket,
            )
          : null,
      initialRoute: user != null ? AppRoutes.home : AppRoutes.login,
    ),
  );
}
