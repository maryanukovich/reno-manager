import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';

TextStyle? _labelStyle(BuildContext context) => Theme.of(context)
    .textTheme
    .labelLarge
    ?.copyWith(fontWeight: FontWeight.w600);

/// Випадний список з підписом над полем, у стилі AppTextField.
class AppDropdownField<T> extends StatelessWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    this.validator,
    this.enabled = true,
    this.hint,
  });

  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final String? Function(T?)? validator;
  final bool enabled;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: _labelStyle(context)),
        const SizedBox(height: 6),
        DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          dropdownColor: AppColors.surface,
          items: items,
          onChanged: enabled ? onChanged : null,
          validator: validator,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}

/// Поле вибору дати (календар) з підписом над полем.
class AppDateField extends FormField<DateTime> {
  AppDateField({
    super.key,
    required String label,
    required DateTime super.initialValue,
    required ValueChanged<DateTime> onChanged,
    super.validator,
    bool enabled = true,
    DateTime? firstDate,
    DateTime? lastDate,
  }) : super(
          autovalidateMode: AutovalidateMode.onUserInteraction,
          builder: (state) {
            final context = state.context;
            final date = state.value ?? initialValue;

            Future<void> pick() async {
              final picked = await showDatePicker(
                context: context,
                initialDate: date,
                firstDate: firstDate ?? DateTime(2020),
                lastDate: lastDate ?? DateTime(2040),
              );
              if (picked != null) {
                state.didChange(picked);
                onChanged(picked);
              }
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: _labelStyle(context)),
                const SizedBox(height: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm + 2),
                  onTap: enabled ? pick : null,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.event_outlined, size: 20),
                      errorText: state.errorText,
                    ),
                    child: Text(formatDate(date)),
                  ),
                ),
              ],
            );
          },
        );
}
