import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_message.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/entity_form.dart';
import '../../core/widgets/form_fields.dart';
import '../../models/catalogs.dart';
import '../../models/repair_task.dart';
import '../../state/renovation_store.dart';

/// Форма створення або редагування ремонтної роботи.
class TaskFormScreen extends StatefulWidget {
  const TaskFormScreen({super.key, this.task, this.initialRoomId});

  final RepairTask? task;

  /// Приміщення, вибране за замовчуванням під час створення.
  final String? initialRoomId;

  static Future<void> open(
    BuildContext context, {
    RepairTask? task,
    String? roomId,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.taskForm),
        builder: (_) => TaskFormScreen(task: task, initialRoomId: roomId),
      ),
    );
  }

  @override
  State<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends State<TaskFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  String? _roomId;
  late String _stage;
  late TaskStatus _status;
  late DateTime _start;
  late DateTime _end;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.task != null;

  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _title = TextEditingController(text: t?.title ?? '');
    _description = TextEditingController(text: t?.description ?? '');
    _roomId = t?.roomId ?? widget.initialRoomId;
    _stage = t?.stage ?? Catalogs.stages.first;
    _status = t?.status ?? TaskStatus.planned;
    final today = DateTime.now();
    _start = t?.startDate ?? DateTime(today.year, today.month, today.day);
    _end = t?.endDate ?? _start.add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _title.dispose();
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
    final existing = widget.task;
    final task = RepairTask(
      id: existing?.id ?? store.newId('t'),
      projectId: existing?.projectId ?? project.id,
      roomId: _roomId!,
      title: _title.text.trim(),
      description: _description.text.trim(),
      stage: _stage,
      startDate: _start,
      endDate: _end,
      status: _status,
    );

    setState(() => _saving = true);
    try {
      await store.saveTask(task);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Не вдалося зберегти роботу. Спробуйте ще раз.';
      });
      return;
    }
    if (!mounted) return;
    final navigator = Navigator.of(context);
    showAppMessage(
      context,
      _isEdit ? 'Зміни роботи збережено.' : 'Роботу додано.',
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final rooms = context.select<RenovationStore, List<DropdownMenuItem<String>>>(
      (s) => [
        for (final room in s.rooms)
          DropdownMenuItem(value: room.id, child: Text(room.name)),
      ],
    );
    final roomExists = rooms.any((item) => item.value == _roomId);

    return EntityForm(
      selected: NavItem.tasks,
      title: _isEdit ? 'Редагування роботи' : 'Нова ремонтна робота',
      subtitle: _isEdit ? widget.task!.title : 'Заплануйте роботу в приміщенні',
      formKey: _formKey,
      isSaving: _saving,
      error: _error,
      onSubmit: _submit,
      fields: [
        AppTextField(
          label: 'Назва роботи',
          controller: _title,
          hint: 'Наприклад, Штукатурка стін',
          prefixIcon: Icons.construction_outlined,
          textInputAction: TextInputAction.next,
          enabled: !_saving,
          validator: (v) =>
              Validators.requiredText(v, field: 'назву роботи', max: 80),
        ),
        AppDropdownField<String>(
          label: 'Приміщення',
          value: roomExists ? _roomId : null,
          enabled: !_saving,
          hint: rooms.isEmpty ? 'Спочатку додайте приміщення' : 'Оберіть приміщення',
          items: rooms,
          onChanged: (v) => setState(() => _roomId = v),
          validator: (v) => v == null ? 'Оберіть приміщення' : null,
        ),
        AppDropdownField<String>(
          label: 'Етап ремонту',
          value: _stage,
          enabled: !_saving,
          items: [
            for (final stage in Catalogs.stages)
              DropdownMenuItem(value: stage, child: Text(stage)),
          ],
          onChanged: (v) => setState(() => _stage = v ?? _stage),
        ),
        AppDropdownField<TaskStatus>(
          label: 'Статус',
          value: _status,
          enabled: !_saving,
          items: [
            for (final status in TaskStatus.values)
              DropdownMenuItem(value: status, child: Text(status.label)),
          ],
          onChanged: (v) => setState(() => _status = v ?? _status),
        ),
        AppDateField(
          label: 'Дата початку',
          initialValue: _start,
          enabled: !_saving,
          onChanged: (d) => setState(() => _start = d),
        ),
        AppDateField(
          key: ValueKey('end-$_start'),
          label: 'Дата завершення',
          initialValue: _end,
          enabled: !_saving,
          onChanged: (d) => _end = d,
          validator: (d) => d != null && d.isBefore(_start)
              ? 'Дата завершення не може бути раніше за початок'
              : null,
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
