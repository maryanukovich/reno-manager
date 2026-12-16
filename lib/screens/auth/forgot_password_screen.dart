import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/auth_layout.dart';
import '../../core/widgets/status_banner.dart';
import '../../state/auth_notifier.dart';

/// Відновлення пароля: Firebase надсилає лист із посиланням для нового пароля.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  String? _sentTo;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthNotifier>();
    if (auth.isLoading) return;
    setState(() => _sentTo = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final email = _emailController.text.trim();
    final ok = await auth.sendPasswordReset(email: email);
    if (!mounted) return;
    if (ok) setState(() => _sentTo = email);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final loading = auth.isLoading;
    final error = auth.failure?.message;

    return AuthLayout(
      title: 'Відновлення пароля',
      subtitle: 'Вкажіть електронну пошту облікового запису',
      children: [
        Form(
          key: _formKey,
          child: AppTextField(
            label: 'Електронна пошта',
            controller: _emailController,
            hint: 'name@example.com',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: Icons.mail_outline,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            enabled: !loading,
            onSubmitted: (_) => _submit(),
            validator: Validators.email,
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 16),
          StatusBanner(message: error, kind: BannerKind.error),
        ],
        if (_sentTo != null) ...[
          const SizedBox(height: 16),
          StatusBanner(
            kind: BannerKind.success,
            message: 'Якщо обліковий запис із адресою $_sentTo існує, на неї '
                'надіслано лист із посиланням для встановлення нового пароля. '
                'Перевірте також папку «Спам».',
          ),
        ],
        const SizedBox(height: 24),
        AppButton(
          label: 'Надіслати інструкцію',
          isLoading: loading,
          onPressed: _submit,
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: loading
              ? null
              : () =>
                  Navigator.of(context).pushReplacementNamed(AppRoutes.login),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: const Text('Повернутися до входу'),
        ),
      ],
    );
  }
}
