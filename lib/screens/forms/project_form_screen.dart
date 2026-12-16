import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/app_message.dart';
import '../../core/widgets/entity_form.dart';
import '../../core/widgets/form_fields.dart';
import '../../models/repair_project.dart';
import '../../state/renovation_store.dart';

/// Форма створення або редагування проєкту ремонту.
class ProjectFormScreen extends StatefulWidget {
  const ProjectFormScreen({super.key, this.project});

  /// Проєкт для редагування; null — створення нового.
  final RepairProject? project;

  static Future<void> open(BuildContext context, {RepairProject? project}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.projectForm),
        builder: (_) => ProjectFormScreen(project: project),
      ),
    );
  }

  @override
  State<ProjectFormScreen> createState() => _ProjectFormScreenState();
}

class _ProjectFormScreenState extends State<ProjectFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _address;
  late final TextEditingController _description;
  late final TextEditingController _budget;
  late DateTime _start;
  late DateTime _end;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.project != null;

  @override
  void initState() {
    super.initState();
    final p = widget.project;
    _name = TextEditingController(text: p?.name ?? '');
    _address = TextEditingController(text: p?.address ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _budget = TextEditingController(
      text: p == null ? '' : p.budget.toStringAsFixed(0),
    );
    final today = DateTime.now();
    _start = p?.startDate ?? DateTime(today.year, today.month, today.day);
    _end = p?.endDate ?? _start.add(const Duration(days: 90));
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _description.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final store = context.read<RenovationStore>();
    final existing = widget.project;
    final project = RepairProject(
      id: existing?.id ?? store.newId('p'),
      name: _name.text.trim(),
      description: _description.text.trim(),
      address: _address.text.trim(),
      startDate: _start,
      endDate: _end,
      budget: Validators.parseNumber(_budget.text)!,
    );

    setState(() => _saving = true);
    try {
      await store.saveProject(project);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Не вдалося зберегти проєкт. Спробуйте ще раз.';
      });
      return;
    }
    if (!mounted) return;
    final navigator = Navigator.of(context);
    showAppMessage(
      context,
      _isEdit ? 'Зміни проєкту збережено.' : 'Проєкт створено.',
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return EntityForm(
      selected: NavItem.projects,
      title: _isEdit ? 'Редагування проєкту' : 'Новий проєкт',
      subtitle: _isEdit ? widget.project!.name : 'Заповніть дані проєкту ремонту',
      formKey: _formKey,
      isSaving: _saving,
      error: _error,
      onSubmit: _submit,
      fields: [
        AppTextField(
          label: 'Назва проєкту',
          controller: _name,
          hint: 'Наприклад, Ремонт квартири',
          prefixIcon: Icons.home_work_outlined,
          textInputAction: TextInputAction.next,
          enabled: !_saving,
          validator: (v) => Validators.requiredText(v, field: 'назву проєкту'),
        ),
        AppTextField(
          label: 'Адреса',
          controller: _address,
          hint: 'м. Львів, вул. Шевченка, 10',
          prefixIcon: Icons.place_outlined,
          textInputAction: TextInputAction.next,
          enabled: !_saving,
          validator: (v) =>
              Validators.requiredText(v, field: 'адресу', min: 3, max: 120),
        ),
        AppTextField(
          label: 'Опис',
          controller: _description,
          maxLines: 3,
          enabled: !_saving,
          validator: (v) => Validators.optionalText(v, max: 500),
        ),
        AppTextField(
          label: 'Бюджет, ₴',
          controller: _budget,
          hint: '450000',
          keyboardType: TextInputType.number,
          prefixIcon: Icons.account_balance_wallet_outlined,
          enabled: !_saving,
          validator: (v) => Validators.positiveNumber(v, field: 'бюджет'),
        ),
        AppDateField(
          label: 'Дата початку',
          initialValue: _start,
          enabled: !_saving,
          onChanged: (d) => setState(() => _start = d),
        ),
        AppDateField(
          // Ключ змушує поле перебудуватися після зміни дати початку.
          key: ValueKey('end-$_start'),
          label: 'Дата завершення',
          initialValue: _end,
          enabled: !_saving,
          onChanged: (d) => _end = d,
          validator: (d) => d != null && d.isBefore(_start)
              ? 'Дата завершення не може бути раніше за початок'
              : null,
        ),
      ],
    );
  }
}
