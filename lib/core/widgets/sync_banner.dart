import 'package:flutter/material.dart';

import '../../data/sync_status.dart';
import '../theme/app_theme.dart';

/// Смуга про стан синхронізації: показується, коли зміни ще не дійшли до хмари
/// (немає зв’язку) або сервер відхилив відкладену зміну.
class SyncBanner extends StatelessWidget {
  const SyncBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: SyncStatus.error,
      builder: (context, error, _) => ValueListenableBuilder<int>(
        valueListenable: SyncStatus.pending,
        builder: (context, pending, _) {
          if (error == null && pending == 0) return const SizedBox.shrink();
          final isError = error != null;
          final color = isError ? AppColors.danger : AppColors.warning;
          final text = isError
              ? error
              : 'Немає зв’язку з хмарою: зміни ($pending) збережено на '
                  'пристрої й синхронізуються, щойно зв’язок відновиться.';
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withValues(alpha: 0.6)),
              ),
              child: Row(
                children: [
                  Icon(isError ? Icons.error_outline : Icons.cloud_off_outlined,
                      size: 18, color: color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(text!,
                        style: Theme.of(context).textTheme.bodySmall),
                  ),
                  if (isError)
                    IconButton(
                      tooltip: 'Закрити',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: SyncStatus.clearError,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
