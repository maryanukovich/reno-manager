import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Ряд вибору фільтра (ChoiceChip). Значення `null` означає «Усі».
class FilterChipsRow<T> extends StatelessWidget {
  const FilterChipsRow({
    super.key,
    required this.options,
    required this.selected,
    required this.labelOf,
    required this.onSelected,
    this.allLabel = 'Усі',
  });

  final List<T> options;
  final T? selected;
  final String Function(T) labelOf;
  final ValueChanged<T?> onSelected;
  final String allLabel;

  Widget _chip(String label, T? value) {
    final isSelected = selected == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      showCheckmark: false,
      selectedColor: AppColors.accent,
      backgroundColor: AppColors.surface,
      side: const BorderSide(color: AppColors.border),
      labelStyle: TextStyle(
        color: isSelected ? AppColors.onAccent : AppColors.textPrimary,
        fontWeight: FontWeight.w600,
      ),
      onSelected: (_) => onSelected(value),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _chip(allLabel, null),
        for (final option in options) _chip(labelOf(option), option),
      ],
    );
  }
}
