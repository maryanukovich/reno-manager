import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/app_shell.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_message.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/status_banner.dart';
import '../../state/auth_notifier.dart';

/// Зміна пароля через Firebase Authentication.
/// Особу користувача повторно підтверджено поточним паролем
/// (reauthenticateWithCredential), після чого виконується updatePassword.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _success = false;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthNotifier>();
    if (auth.isLoading) return;
    setState(() => _success = false);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ok = await auth.changePassword(
      currentPassword: _currentController.text,
      newPassword: _newController.text,
    );
    if (!mounted || !ok) return;
    _formKey.currentState?.reset();
    _currentController.clear();
    _newController.clear();
    _confirmController.clear();
    setState(() => _success = true);
    showAppMessage(context, 'Пароль успішно змінено.');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final loading = auth.isLoading;
    final failure = auth.failure;
    return AppShell(
      selected: NavItem.profile,
      title: 'Зміна пароля',
      subtitle: 'Введіть поточний і новий пароль',
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: AppCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppTextField(
                      label: 'Поточний пароль',
                      controller: _currentController,
                      isPassword: true,
                      textInputAction: TextInputAction.next,
                      enabled: !loading,
                      validator: (v) => Validators.notEmpty(
                        v,
                        'Введіть поточний пароль',
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Новий пароль',
                      controller: _newController,
                      hint: 'Щонайменше 8 символів, літери та цифри',
                      isPassword: true,
                      textInputAction: TextInputAction.next,
                      enabled: !loading,
                      validator: (v) => v == _currentController.text &&
                              (v?.isNotEmpty ?? false)
                          ? 'Новий пароль має відрізнятися від поточного'
                          : Validators.newPassword(v),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Підтвердіть новий пароль',
                      controller: _confirmController,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      enabled: !loading,
                      onSubmitted: (_) => _submit(),
                      validator: (v) =>
                          Validators.confirmPassword(v, _newController.text),
                    ),
                    if (failure != null) ...[
                      const SizedBox(height: 16),
                      StatusBanner(
                        message: failure.message,
                        kind: BannerKind.error,
                        action: failure.requiresRecentLogin
                            ? TextButton(
                                onPressed: () => AppNavigator.logout(context),
                                child: const Text('Вийти та увійти знову'),
                              )
                            : null,
                      ),
                    ],
                    if (_success) ...[
                      const SizedBox(height: 16),
                      const StatusBanner(
                        message: 'Пароль успішно змінено. Використовуйте '
                            'новий пароль під час наступного входу.',
                        kind: BannerKind.success,
                      ),
                    ],
                    const SizedBox(height: 24),
                    AppButton(
                      label: 'Підтвердити зміну',
                      isLoading: loading,
                      onPressed: _submit,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
