import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_message.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_layout.dart';
import '../../core/widgets/status_banner.dart';
import '../../state/auth_notifier.dart';

/// Реєстрація користувача через Firebase Authentication (email + пароль).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthNotifier>();
    if (auth.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ok = await auth.signUp(
      name: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted || !ok) return;
    showAppMessage(context, 'Обліковий запис створено. Ласкаво просимо!');
    // Після успішної реєстрації Firebase автоматично виконує вхід.
    Navigator.of(context).pushReplacementNamed(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: AppColors.textSecondary);

    final auth = context.watch<AuthNotifier>();
    final loading = auth.isLoading;
    final error = auth.failure?.message;

    return AuthLayout(
      title: 'Реєстрація',
      subtitle: 'Створіть обліковий запис RenoManager',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Ім’я',
                controller: _nameController,
                hint: 'Ваше ім’я',
                prefixIcon: Icons.person_outline,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.givenName],
                enabled: !loading,
                validator: Validators.name,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Електронна пошта',
                controller: _emailController,
                hint: 'name@example.com',
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.mail_outline,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                enabled: !loading,
                validator: Validators.email,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Пароль',
                controller: _passwordController,
                hint: 'Щонайменше 8 символів, літери та цифри',
                isPassword: true,
                prefixIcon: Icons.lock_outline,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                enabled: !loading,
                validator: Validators.newPassword,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Повторіть пароль',
                controller: _confirmController,
                hint: 'Введіть пароль ще раз',
                isPassword: true,
                prefixIcon: Icons.lock_outline,
                textInputAction: TextInputAction.done,
                enabled: !loading,
                onSubmitted: (_) => _submit(),
                validator: (value) =>
                    Validators.confirmPassword(value, _passwordController.text),
              ),
            ],
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 16),
          StatusBanner(message: error, kind: BannerKind.error),
        ],
        const SizedBox(height: 24),
        AppButton(
          label: 'Зареєструватися',
          isLoading: loading,
          onPressed: _submit,
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Вже є обліковий запис?', style: muted),
            TextButton(
              onPressed: loading
                  ? null
                  : () => Navigator.of(context)
                      .pushReplacementNamed(AppRoutes.login),
              child: const Text('Увійти'),
            ),
          ],
        ),
      ],
    );
  }
}
