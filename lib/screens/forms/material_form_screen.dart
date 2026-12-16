import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_message.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/entity_form.dart';
import '../../core/widgets/form_fields.dart';
import '../../models/catalogs.dart';
import '../../models/material_item.dart';
import '../../state/renovation_store.dart';

/// Форма створення або редагування будівельного матеріалу.
class MaterialFormScreen extends StatefulWidget {
  const MaterialFormScreen({super.key, this.item});

  final MaterialItem? item;

  static Future<void> open(BuildContext context, {MaterialItem? item}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.materialForm),
        builder: (_) => MaterialFormScreen(item: item),
      ),
    );
  }

  @override
  State<MaterialFormScreen> createState() => _MaterialFormScreenState();
}

class _MaterialFormScreenState extends State<MaterialFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _quantity;
  late final TextEditingController _price;
  late String _unit;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final m = widget.item;
    _name = TextEditingController(text: m?.name ?? '');
    _quantity =
        TextEditingController(text: m == null ? '' : formatQuantity(m.quantity));
    _price = TextEditingController(
      text: m == null ? '' : m.price.toStringAsFixed(m.price % 1 == 0 ? 0 : 2),
    );
    _unit = m?.unit ?? Catalogs.units.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _quantity.dispose();
    _price.dispose();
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
    final existing = widget.item;
    final item = MaterialItem(
      id: existing?.id ?? store.newId('m'),
      projectId: existing?.projectId ?? project.id,
      name: _name.text.trim(),
      quantity: Validators.parseNumber(_quantity.text)!,
      unit: _unit,
      price: Validators.parseNumber(_price.text)!,
    );

    setState(() => _saving = true);
    try {
      await store.saveMaterial(item);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Не вдалося зберегти матеріал. Спробуйте ще раз.';
      });
      return;
    }
    if (!mounted) return;
    final navigator = Navigator.of(context);
    showAppMessage(
      context,
      _isEdit ? 'Зміни матеріалу збережено.' : 'Матеріал додано.',
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final units = Catalogs.units.contains(_unit)
        ? Catalogs.units
        : [...Catalogs.units, _unit];
    return EntityForm(
      selected: NavItem.materials,
      title: _isEdit ? 'Редагування матеріалу' : 'Новий матеріал',
      subtitle: _isEdit ? widget.item!.name : 'Додайте матеріал до проєкту',
      formKey: _formKey,
      isSaving: _saving,
      error: _error,
      onSubmit: _submit,
      fields: [
        AppTextField(
          label: 'Назва матеріалу',
          controller: _name,
          hint: 'Наприклад, Гіпсова штукатурка',
          prefixIcon: Icons.inventory_2_outlined,
          textInputAction: TextInputAction.next,
          enabled: !_saving,
          validator: (v) =>
              Validators.requiredText(v, field: 'назву матеріалу', max: 80),
        ),
        AppTextField(
          label: 'Кількість',
          controller: _quantity,
          hint: '40',
          keyboardType: TextInputType.number,
          enabled: !_saving,
          validator: (v) =>
              Validators.positiveNumber(v, field: 'кількість', max: 1000000),
        ),
        AppDropdownField<String>(
          label: 'Одиниця виміру',
          value: _unit,
          enabled: !_saving,
          items: [
            for (final unit in units)
              DropdownMenuItem(value: unit, child: Text(unit)),
          ],
          onChanged: (v) => setState(() => _unit = v ?? _unit),
        ),
        AppTextField(
          label: 'Ціна за одиницю, ₴',
          controller: _price,
          hint: '320',
          keyboardType: TextInputType.number,
          prefixIcon: Icons.payments_outlined,
          enabled: !_saving,
          validator: (v) => Validators.positiveNumber(v, field: 'ціну'),
        ),
      ],
    );
  }
}
