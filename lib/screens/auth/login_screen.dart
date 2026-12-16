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

/// Вхід за електронною поштою та паролем через Firebase Authentication.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthNotifier>();
    if (auth.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ok = await auth.signIn(
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted || !ok) return;
    showAppMessage(context, 'Вхід виконано успішно.');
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
      title: 'Вхід до системи',
      subtitle: 'Введіть електронну пошту та пароль',
      children: [
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                hint: 'Ваш пароль',
                isPassword: true,
                prefixIcon: Icons.lock_outline,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                enabled: !loading,
                onSubmitted: (_) => _submit(),
                validator: Validators.loginPassword,
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: loading
                ? null
                : () => Navigator.of(context).pushNamed(AppRoutes.forgotPassword),
            child: const Text('Забули пароль?'),
          ),
        ),
        if (error != null) ...[
          StatusBanner(message: error, kind: BannerKind.error),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 4),
        AppButton(label: 'Увійти', isLoading: loading, onPressed: _submit),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Немає облікового запису?', style: muted),
            TextButton(
              onPressed: loading
                  ? null
                  : () => Navigator.of(context).pushNamed(AppRoutes.register),
              child: const Text('Зареєструватися'),
            ),
          ],
        ),
      ],
    );
  }
}
