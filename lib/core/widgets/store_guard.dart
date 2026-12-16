import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/renovation_store.dart';
import '../theme/app_theme.dart';
import 'app_button.dart';
import 'app_card.dart';

/// Показує стан завантаження, помилку читання або порожній стан (немає проєктів)
/// і лише коли дані готові — будує вміст через [builder].
///
/// Використовує Consumer<RenovationStore>, тому перебудовується під час змін.
class StoreGuard extends StatelessWidget {
  const StoreGuard({
    super.key,
    required this.builder,
    this.requireProject = true,
    this.onCreateProject,
  });

  final Widget Function(BuildContext context, RenovationStore store) builder;

  /// Якщо true, для показу вмісту потрібен хоча б один проєкт.
  final bool requireProject;
  final VoidCallback? onCreateProject;

  @override
  Widget build(BuildContext context) {
    return Consumer<RenovationStore>(
      builder: (context, store, _) =>
          placeholder(
            context,
            store,
            requireProject: requireProject,
            onCreateProject: onCreateProject,
          ) ??
          builder(context, store),
    );
  }

  /// Повертає віджет стану (завантаження, помилка, немає проєктів) або null,
  /// якщо дані готові до відображення. Використовується й екранами зі sliver-списками.
  static Widget? placeholder(
    BuildContext context,
    RenovationStore store, {
    bool requireProject = true,
    VoidCallback? onCreateProject,
  }) {
    if (store.isLoading || store.status == DataStatus.idle) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (store.hasError) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.error_outline, color: AppColors.danger),
                SizedBox(width: 8),
                Text('Не вдалося завантажити дані'),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              store.errorMessage ?? 'Спробуйте ще раз.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AppButton(
                  label: 'Спробувати знову',
                  icon: Icons.refresh,
                  expanded: false,
                  onPressed: store.reload,
                ),
                AppButton(
                  label: 'Скинути до початкових даних',
                  variant: AppButtonVariant.outlined,
                  expanded: false,
                  onPressed: store.resetToSeed,
                ),
              ],
            ),
          ],
        ),
      );
    }
    if (requireProject && store.activeProject == null) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Проєктів ще немає'),
            const SizedBox(height: 8),
            Text(
              'Створіть перший проєкт ремонту, щоб додавати приміщення, роботи, витрати та матеріали.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            if (onCreateProject != null) ...[
              const SizedBox(height: 16),
              AppButton(
                label: 'Створити проєкт',
                icon: Icons.add,
                expanded: false,
                onPressed: onCreateProject,
              ),
            ],
          ],
        ),
      );
    }
    return null;
  }
}
