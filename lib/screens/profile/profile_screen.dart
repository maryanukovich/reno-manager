import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/layout/app_shell.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/user_avatar.dart';
import '../../core/widgets/app_message.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../services/monitoring/error_reporter.dart';
import '../../state/auth_notifier.dart';
import '../../state/auth_status_scope.dart';
import '../../state/renovation_store.dart';
import 'edit_profile_dialog.dart';

/// Профіль користувача: дані беруться з Firebase Authentication
/// й оновлюються автоматично після редагування.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _sendTestError(BuildContext context) async {
    final errors = context.read<ErrorReporter>();
    final messenger = ScaffoldMessenger.of(context);
    if (!errors.isEnabled) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Sentry вимкнено: запустіть застосунок із параметром --dart-define=SENTRY_DSN=...',
          ),
        ),
      );
      return;
    }
    await errors.recordError(
      StateError('Тестова помилка RenoManager (лабораторна робота №4)'),
      StackTrace.current,
      reason: 'manual_test_error',
    );
    messenger.showSnackBar(
      const SnackBar(content: Text('Тестову помилку надіслано до Sentry.')),
    );
  }

  Future<void> _syncWithCloud(BuildContext context) async {
    final store = context.read<RenovationStore>();
    await store.reload();
    if (!context.mounted) return;
    showAppMessage(
      context,
      store.hasError
          ? 'Не вдалося отримати дані з хмари.'
          : 'Дані синхронізовано з хмарою.',
    );
  }

  Future<void> _resetCloudData(BuildContext context) async {
    final store = context.read<RenovationStore>();
    final confirmed = await confirmAction(
      context,
      title: 'Скинути дані?',
      message: 'Усі ваші проєкти, роботи, витрати та матеріали буде замінено '
          'початковими демонстраційними даними.',
      confirmLabel: 'Скинути',
    );
    if (!confirmed || !context.mounted) return;
    await store.resetToSeed();
    if (!context.mounted) return;
    showAppMessage(
      context,
      store.hasError
          ? 'Не вдалося скинути дані.'
          : 'Дані скинуто до початкових.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppShell(
      selected: NavItem.profile,
      title: 'Профіль',
      subtitle: 'Керування обліковим записом',
      children: [
        Consumer<AuthNotifier>(
          builder: (context, auth, _) {
            final user = auth.user;
            if (user == null) return const SizedBox.shrink();
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: AppCard(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: UserAvatar(
                          name: user.name,
                          photoUrl: user.photoUrl,
                          radius: 44,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        user.name,
                        textAlign: TextAlign.center,
                        style: textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        user.email,
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: 'Редагувати профіль',
                        icon: Icons.edit_outlined,
                        variant: AppButtonVariant.outlined,
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (_) => AuthStatusScope(
                            child: EditProfileDialog(user: user),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        label: 'Змінити пароль',
                        icon: Icons.lock_outline,
                        variant: AppButtonVariant.outlined,
                        onPressed: () => AppNavigator.push(
                          context,
                          AppRoutes.changePassword,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        label: 'Вийти з облікового запису',
                        icon: Icons.logout,
                        variant: AppButtonVariant.danger,
                        onPressed: () => AppNavigator.logout(context),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: AppCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Дані в хмарі',
                    style: textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Проєкти, роботи, витрати, матеріали та метадані фотографій '
                    'зберігаються в Cloud Firestore, а файли фото в хмарному '
                    'сховищі окремо для кожного облікового запису. Налаштування '
                    'списків (сортування, поточний проєкт) лишаються на цьому '
                    'пристрої.',
                    style: textTheme.bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Синхронізувати з хмарою',
                    icon: Icons.cloud_sync_outlined,
                    variant: AppButtonVariant.outlined,
                    onPressed: () => _syncWithCloud(context),
                  ),
                  const SizedBox(height: 8),
                  AppButton(
                    label: 'Скинути дані до початкових',
                    icon: Icons.restart_alt,
                    variant: AppButtonVariant.outlined,
                    onPressed: () => _resetCloudData(context),
                  ),
                ],
              ),
            ),
          ),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: AppCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Діагностика',
                    style: textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Середовище: ${AppConfig.appEnv} · логування: '
                    '${AppConfig.enableLogging ? 'увімкнено' : 'вимкнено'}',
                    key: const Key('env-info'),
                    style: textTheme.bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Надсилає тестову помилку до Sentry. Firebase Crashlytics не '
                    'підтримує Web, тому звіти про помилки збираються через Sentry.',
                    style: textTheme.bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: 'Згенерувати тестову помилку',
                    icon: Icons.bug_report_outlined,
                    variant: AppButtonVariant.outlined,
                    onPressed: () => _sendTestError(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
