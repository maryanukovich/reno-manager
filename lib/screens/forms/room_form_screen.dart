import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_message.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/entity_form.dart';
import '../../core/widgets/form_fields.dart';
import '../../models/catalogs.dart';
import '../../models/room.dart';
import '../../state/renovation_store.dart';

/// Форма створення або редагування приміщення.
class RoomFormScreen extends StatefulWidget {
  const RoomFormScreen({super.key, this.room});

  final Room? room;

  static Future<void> open(BuildContext context, {Room? room}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.roomForm),
        builder: (_) => RoomFormScreen(room: room),
      ),
    );
  }

  @override
  State<RoomFormScreen> createState() => _RoomFormScreenState();
}

class _RoomFormScreenState extends State<RoomFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _area;
  late final TextEditingController _description;
  late String _type;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.room != null;

  @override
  void initState() {
    super.initState();
    final r = widget.room;
    _name = TextEditingController(text: r?.name ?? '');
    _area = TextEditingController(
      text: r == null ? '' : r.area.toStringAsFixed(r.area % 1 == 0 ? 0 : 1),
    );
    _description = TextEditingController(text: r?.description ?? '');
    _type = r?.type ?? Catalogs.roomTypes.first;
  }

  @override
  void dispose() {
    _name.dispose();
    _area.dispose();
    _description.dispose();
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
    final existing = widget.room;
    final room = existing == null
        ? Room(
            id: store.newId('r'),
            projectId: project.id,
            name: _name.text.trim(),
            type: _type,
            area: Validators.parseNumber(_area.text)!,
            description: _description.text.trim(),
          )
        : existing.copyWith(
            name: _name.text.trim(),
            type: _type,
            area: Validators.parseNumber(_area.text)!,
            description: _description.text.trim(),
          );

    setState(() => _saving = true);
    try {
      await store.saveRoom(room);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Не вдалося зберегти приміщення. Спробуйте ще раз.';
      });
      return;
    }
    if (!mounted) return;
    final navigator = Navigator.of(context);
    showAppMessage(
      context,
      _isEdit ? 'Зміни приміщення збережено.' : 'Приміщення додано.',
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return EntityForm(
      selected: NavItem.rooms,
      title: _isEdit ? 'Редагування приміщення' : 'Нове приміщення',
      subtitle: _isEdit ? widget.room!.name : 'Додайте приміщення до проєкту',
      formKey: _formKey,
      isSaving: _saving,
      error: _error,
      onSubmit: _submit,
      fields: [
        AppTextField(
          label: 'Назва',
          controller: _name,
          hint: 'Наприклад, Вітальня',
          prefixIcon: Icons.meeting_room_outlined,
          textInputAction: TextInputAction.next,
          enabled: !_saving,
          validator: (v) =>
              Validators.requiredText(v, field: 'назву приміщення', max: 60),
        ),
        AppDropdownField<String>(
          label: 'Тип приміщення',
          value: _type,
          enabled: !_saving,
          items: [
            for (final type in Catalogs.roomTypes)
              DropdownMenuItem(value: type, child: Text(type)),
          ],
          onChanged: (v) => setState(() => _type = v ?? _type),
        ),
        AppTextField(
          label: 'Площа, м²',
          controller: _area,
          hint: '18',
          keyboardType: TextInputType.number,
          prefixIcon: Icons.straighten_outlined,
          enabled: !_saving,
          validator: (v) =>
              Validators.positiveNumber(v, field: 'площу', max: 10000),
        ),
        AppTextField(
          label: 'Опис',
          controller: _description,
          maxLines: 3,
          enabled: !_saving,
          validator: (v) => Validators.optionalText(v),
        ),
      ],
    );
  }
}
