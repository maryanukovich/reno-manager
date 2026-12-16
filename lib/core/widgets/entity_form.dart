import 'package:flutter/material.dart';

import '../layout/app_shell.dart';
import '../navigation/app_routes.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'status_banner.dart';

/// Спільний каркас форм створення/редагування: заголовок, поля, повідомлення
/// про помилку збереження та кнопки «Зберегти» / «Скасувати».
class EntityForm extends StatelessWidget {
  const EntityForm({
    super.key,
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.formKey,
    required this.fields,
    required this.onSubmit,
    required this.isSaving,
    this.error,
    this.submitLabel = 'Зберегти',
  });

  final NavItem selected;
  final String title;
  final String subtitle;
  final GlobalKey<FormState> formKey;
  final List<Widget> fields;
  final VoidCallback onSubmit;
  final bool isSaving;
  final String? error;
  final String submitLabel;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isSaving,
      child: AppShell(
        selected: selected,
        title: title,
        subtitle: subtitle,
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < fields.length; i++) ...[
                        if (i > 0) const SizedBox(height: 16),
                        fields[i],
                      ],
                      if (error != null) ...[
                        const SizedBox(height: 16),
                        StatusBanner(message: error!, kind: BannerKind.error),
                      ],
                      const SizedBox(height: 24),
                      AppButton(
                        label: submitLabel,
                        icon: Icons.check,
                        isLoading: isSaving,
                        onPressed: onSubmit,
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        label: 'Скасувати',
                        variant: AppButtonVariant.outlined,
                        onPressed:
                            isSaving ? null : () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
