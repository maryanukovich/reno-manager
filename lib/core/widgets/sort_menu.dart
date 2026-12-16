import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Випадний список вибору способу сортування (з підписом ліворуч).
class SortMenu<T> extends StatelessWidget {
  const SortMenu({
    super.key,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onChanged,
  });

  final T value;
  final List<T> options;
  final String Function(T) labelOf;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: AppColors.textSecondary);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.sort, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'Сортування:',
            style: muted,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            dropdownColor: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            items: [
              for (final option in options)
                DropdownMenuItem<T>(value: option, child: Text(labelOf(option))),
            ],
            onChanged: (next) {
              if (next != null) onChanged(next);
            },
          ),
        ),
      ],
    );
  }
}
