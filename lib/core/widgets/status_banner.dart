import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum BannerKind { error, success, info }

/// Банер зі станом операції: помилка, успіх або інформація.
/// Може містити додаткову дію (наприклад, «Вийти та увійти знову»).
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.message,
    this.kind = BannerKind.info,
    this.action,
  });

  final String message;
  final BannerKind kind;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (kind) {
      BannerKind.error => (AppColors.danger, Icons.error_outline),
      BannerKind.success => (AppColors.success, Icons.check_circle_outline),
      BannerKind.info => (AppColors.info, Icons.info_outline),
    };
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withAlpha(28),
          borderRadius: BorderRadius.circular(AppRadius.sm + 2),
          border: Border.all(color: color.withAlpha(120)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 20, color: color),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    message,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            if (action != null) ...[
              const SizedBox(height: 8),
              Align(alignment: Alignment.centerLeft, child: action!),
            ],
          ],
        ),
      ),
    );
  }
}
