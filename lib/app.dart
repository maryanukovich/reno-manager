import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/navigation/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'core/media/photo_picker.dart';
import 'data/renovation_backend.dart';
import 'data/settings_repository.dart';
import 'data/storage/file_storage_repository.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/profile/change_password_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/projects/budget_screen.dart';
import 'screens/projects/expenses_screen.dart';
import 'screens/projects/materials_screen.dart';
import 'screens/projects/projects_screen.dart';
import 'screens/projects/rooms_screen.dart';
import 'screens/projects/tasks_screen.dart';
import 'services/analytics/analytics_service.dart';
import 'services/auth/auth_repository.dart';
import 'services/monitoring/error_reporter.dart';
import 'state/auth_notifier.dart';
import 'state/auth_status_scope.dart';
import 'state/photo_upload_notifier.dart';
import 'state/renovation_store.dart';
import 'core/config/app_config.dart';

/// Кореневий віджет застосунку RenoManager.
///
/// Керування станом побудоване на Provider:
/// - [AuthNotifier] — автентифікація та профіль;
/// - [RenovationStore] — проєкти, приміщення, роботи, витрати, матеріали та
///   фотографії (дані в Cloud Firestore через репозиторії [RenovationBackend]);
/// - [PhotoUploadNotifier] — додавання й видалення фотографій.
class RenoManagerApp extends StatefulWidget {
  const RenoManagerApp({
    super.key,
    required this.auth,
    this.analytics = const NoopAnalyticsService(),
    this.errors = const NoopErrorReporter(),
    this.backendFactory,
    this.settingsRepository,
    this.fileStorage,
    this.photoPicker,
    this.initialRoute,
  });

  final AuthRepository auth;
  final AnalyticsService analytics;
  final ErrorReporter errors;

  /// Фабрика Firestore-репозиторіїв користувача. Якщо не задана, використовується
  /// «хмара» в пам’яті (тести).
  final BackendFactory? backendFactory;

  /// Локальні налаштування (SharedPreferences). За замовчуванням: у пам’яті.
  final SettingsRepository? settingsRepository;

  /// Хмарне сховище файлів. Якщо null, додавання фото вимкнено.
  final FileStorageRepository? fileStorage;

  /// Вибір фотографій з пристрою. За замовчуванням: плагін image_picker.
  final PhotoPicker? photoPicker;

  /// Початковий маршрут. За замовчуванням: головна, якщо сеанс відновлено,
  /// інакше — вхід.
  final String? initialRoute;

  @override
  State<RenoManagerApp> createState() => _RenoManagerAppState();
}

class _RenoManagerAppState extends State<RenoManagerApp> {
  static final Map<String, WidgetBuilder> _routes = {
    AppRoutes.login: (_) => const AuthStatusScope(child: LoginScreen()),
    AppRoutes.register: (_) => const AuthStatusScope(child: RegisterScreen()),
    AppRoutes.forgotPassword: (_) =>
        const AuthStatusScope(child: ForgotPasswordScreen()),
    AppRoutes.home: (_) => const HomeScreen(),
    AppRoutes.profile: (_) => const ProfileScreen(),
    AppRoutes.changePassword: (_) =>
        const AuthStatusScope(child: ChangePasswordScreen()),
    AppRoutes.projects: (_) => const ProjectsScreen(),
    AppRoutes.rooms: (_) => const RoomsScreen(),
    AppRoutes.tasks: (_) => const TasksScreen(),
    AppRoutes.expenses: (_) => const ExpensesScreen(),
    AppRoutes.budget: (_) => const BudgetScreen(),
    AppRoutes.materials: (_) => const MaterialsScreen(),
  };

  /// Маршрути, доступні без входу.
  static const Set<String> _publicRoutes = {
    AppRoutes.login,
    AppRoutes.register,
    AppRoutes.forgotPassword,
  };

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final List<NavigatorObserver> _observers =
      widget.analytics.navigatorObservers;
  late final AuthNotifier _authNotifier;
  late final RenovationStore _store;
  late final PhotoUploadNotifier _photoNotifier;
  String? _lastUid;

  @override
  void initState() {
    super.initState();
    _authNotifier = AuthNotifier(
      repository: widget.auth,
      analytics: widget.analytics,
      errors: widget.errors,
    );
    _store = RenovationStore(
      backendFactory:
          widget.backendFactory ?? InMemoryRenovationCloud().backendFor,
      settingsRepository:
          widget.settingsRepository ?? InMemorySettingsRepository(),
      storage: widget.fileStorage,
    );
    _photoNotifier = PhotoUploadNotifier(
      store: _store,
      picker: widget.photoPicker ?? ImagePickerPhotoPicker(),
    );
    _lastUid = _authNotifier.user?.uid;
    widget.analytics.setUserId(_lastUid);
    _store.bindUser(_lastUid);
    _authNotifier.addListener(_onAuthChanged);
  }

  /// Реагує на вхід і вихід: підключає хмарні дані користувача до стану
  /// і повертає на екран входу після завершення сеансу.
  void _onAuthChanged() {
    final uid = _authNotifier.user?.uid;
    if (uid == _lastUid) return;
    final wasSignedIn = _lastUid != null;
    _lastUid = uid;
    widget.analytics.setUserId(uid);
    _store.bindUser(uid);
    if (wasSignedIn && uid == null) {
      _navigatorKey.currentState
          ?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    }
  }

  @override
  void dispose() {
    _authNotifier.removeListener(_onAuthChanged);
    _authNotifier.dispose();
    _photoNotifier.dispose();
    _store.dispose();
    super.dispose();
  }

  String get _startRoute =>
      widget.initialRoute ??
      (widget.auth.currentUser != null ? AppRoutes.home : AppRoutes.login);

  /// Створює маршрут і не пускає неавторизованого користувача на закриті екрани.
  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    final signedIn = widget.auth.currentUser != null;
    var name = settings.name;
    var builder = _routes[name];
    if (builder == null || (!signedIn && !_publicRoutes.contains(name))) {
      name = signedIn ? AppRoutes.home : AppRoutes.login;
      builder = _routes[name]!;
    }
    return MaterialPageRoute<void>(
      settings: RouteSettings(name: name, arguments: settings.arguments),
      builder: builder,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AnalyticsService>.value(value: widget.analytics),
        Provider<ErrorReporter>.value(value: widget.errors),
        ChangeNotifierProvider<AuthNotifier>.value(value: _authNotifier),
        ChangeNotifierProvider<RenovationStore>.value(value: _store),
        ChangeNotifierProvider<PhotoUploadNotifier>.value(value: _photoNotifier),
      ],
      child: MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        navigatorKey: _navigatorKey,
        navigatorObservers: _observers,
        initialRoute: _startRoute,
        // Один початковий маршрут (за замовчуванням Flutter будує ще й «/»).
        onGenerateInitialRoutes: (initialRoute) =>
            [_onGenerateRoute(RouteSettings(name: initialRoute))],
        onGenerateRoute: _onGenerateRoute,
        // У середовищі dev у кутку показується стрічка DEV, у prod її немає.
        builder: (context, child) => AppConfig.isProduction
            ? child!
            : Banner(
                message: 'DEV',
                location: BannerLocation.bottomEnd,
                child: child!,
              ),
      ),
    );
  }
}
