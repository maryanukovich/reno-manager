import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_message.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/entity_form.dart';
import '../../core/widgets/form_fields.dart';
import '../../models/catalogs.dart';
import '../../models/expense.dart';
import '../../state/renovation_store.dart';

/// Форма створення або редагування витрати.
class ExpenseFormScreen extends StatefulWidget {
  const ExpenseFormScreen({super.key, this.expense});

  final Expense? expense;

  static Future<void> open(BuildContext context, {Expense? expense}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.expenseForm),
        builder: (_) => ExpenseFormScreen(expense: expense),
      ),
    );
  }

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _amount;
  late String _category;
  late DateTime _date;
  String? _taskId;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.expense != null;

  @override
  void initState() {
    super.initState();
    final e = widget.expense;
    _title = TextEditingController(text: e?.title ?? '');
    _description = TextEditingController(text: e?.description ?? '');
    _amount = TextEditingController(
      text: e == null ? '' : e.amount.toStringAsFixed(e.amount % 1 == 0 ? 0 : 2),
    );
    _category = e?.category ?? Catalogs.expenseCategories.first;
    final today = DateTime.now();
    _date = e?.date ?? DateTime(today.year, today.month, today.day);
    _taskId = e?.taskId;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final store = context.read<RenovationStore>();
    final project = store.activeProject;
    if (project == null) {
      setState(() => _error = 'Спершу створіть проєкт.');
      return;
    }
    final existing = widget.expense;
    final expense = Expense(
      id: existing?.id ?? store.newId('e'),
      projectId: existing?.projectId ?? project.id,
      title: _title.text.trim(),
      description: _description.text.trim(),
      category: _category,
      amount: Validators.parseNumber(_amount.text)!,
      date: _date,
      taskId: _taskId,
    );

    setState(() => _saving = true);
    try {
      await store.saveExpense(expense);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Не вдалося зберегти витрату. Спробуйте ще раз.';
      });
      return;
    }
    if (!mounted) return;
    final navigator = Navigator.of(context);
    showAppMessage(
      context,
      _isEdit ? 'Зміни витрати збережено.' : 'Витрату додано.',
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final tasks = context.select<RenovationStore, List<DropdownMenuItem<String?>>>(
      (s) => [
        const DropdownMenuItem<String?>(value: null, child: Text('Без прив’язки')),
        for (final task in s.tasks)
          DropdownMenuItem<String?>(value: task.id, child: Text(task.title)),
      ],
    );
    final taskExists = tasks.any((item) => item.value == _taskId);

    return EntityForm(
      selected: NavItem.expenses,
      title: _isEdit ? 'Редагування витрати' : 'Нова витрата',
      subtitle: _isEdit ? widget.expense!.title : 'Додайте запис про витрату',
      formKey: _formKey,
      isSaving: _saving,
      error: _error,
      onSubmit: _submit,
      fields: [
        AppTextField(
          label: 'Назва',
          controller: _title,
          hint: 'Наприклад, Шпаклівка',
          prefixIcon: Icons.receipt_long_outlined,
          textInputAction: TextInputAction.next,
          enabled: !_saving,
          validator: (v) => Validators.requiredText(v, field: 'назву витрати'),
        ),
        AppTextField(
          label: 'Сума, ₴',
          controller: _amount,
          hint: '2500',
          keyboardType: TextInputType.number,
          prefixIcon: Icons.payments_outlined,
          enabled: !_saving,
          validator: (v) => Validators.positiveNumber(v, field: 'суму'),
        ),
        AppDropdownField<String>(
          label: 'Категорія',
          value: _category,
          enabled: !_saving,
          items: [
            for (final category in Catalogs.expenseCategories)
              DropdownMenuItem(value: category, child: Text(category)),
          ],
          onChanged: (v) => setState(() => _category = v ?? _category),
        ),
        AppDateField(
          label: 'Дата витрати',
          initialValue: _date,
          enabled: !_saving,
          onChanged: (d) => _date = d,
        ),
        AppDropdownField<String?>(
          label: 'Пов’язана робота (необов’язково)',
          value: taskExists ? _taskId : null,
          enabled: !_saving,
          items: tasks,
          onChanged: (v) => setState(() => _taskId = v),
        ),
        AppTextField(
          label: 'Опис',
          controller: _description,
          maxLines: 2,
          enabled: !_saving,
          validator: (v) => Validators.optionalText(v),
        ),
      ],
    );
  }
}
