import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/app_shell.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_chips.dart';
import '../../core/widgets/repair_task_card.dart';
import '../../core/widgets/sort_menu.dart';
import '../../core/widgets/store_guard.dart';
import '../../models/renovation_settings.dart';
import '../../models/repair_task.dart';
import '../../models/room.dart';
import '../../state/renovation_store.dart';
import '../details/task_details_screen.dart';
import '../forms/project_form_screen.dart';
import '../forms/task_form_screen.dart';

/// Ремонтні роботи поточного проєкту (за потреби — лише для одного приміщення).
/// Фільтр за статусом і приміщенням, сортування зберігається в налаштуваннях користувача.
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key, this.room});

  final Room? room;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  TaskStatus? _status;
  String? _roomId;

  @override
  void initState() {
    super.initState();
    _roomId = widget.room?.id;
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RenovationStore>();
    final placeholder = StoreGuard.placeholder(
      context,
      store,
      onCreateProject: () => ProjectFormScreen.open(context),
    );
    final rooms = store.rooms;
    // Якщо вибране приміщення видалено, фільтр скидається.
    final roomId = rooms.any((r) => r.id == _roomId) ? _roomId : null;
    final tasks = placeholder == null
        ? store.filteredTasks(status: _status, roomId: roomId)
        : const <RepairTask>[];
    final room = store.roomById(roomId ?? '');

    return AppShell(
      selected: NavItem.tasks,
      title: 'Ремонтні роботи',
      subtitle: room == null
          ? store.activeProject?.name
          : 'Приміщення: ${room.name}',
      actions: [
        AppButton(
          label: 'Додати роботу',
          icon: Icons.add,
          expanded: false,
          onPressed: placeholder == null
              ? () => TaskFormScreen.open(context, roomId: roomId)
              : null,
        ),
      ],
      slivers: [
        if (placeholder != null)
          SliverToBoxAdapter(child: placeholder)
        else if (tasks.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(
              message: 'За вибраними умовами робіт немає.',
              icon: Icons.filter_alt_off_outlined,
            ),
          )
        else
          SliverList.separated(
            itemCount: tasks.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final task = tasks[index];
              return RepairTaskCard(
                task: task,
                roomName: store.roomById(task.roomId)?.name ?? '—',
                onTap: () => TaskDetailsScreen.open(context, task.id),
              );
            },
          ),
      ],
      children: [
        if (placeholder == null) ...[
          FilterChipsRow<TaskStatus>(
            options: TaskStatus.values,
            selected: _status,
            labelOf: (s) => s.label,
            onSelected: (s) => setState(() => _status = s),
          ),
          Wrap(
            spacing: 24,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _RoomFilter(
                rooms: rooms,
                value: roomId,
                onChanged: (id) => setState(() => _roomId = id),
              ),
              SortMenu<TaskSort>(
                value: store.settings.taskSort,
                options: TaskSort.values,
                labelOf: (s) => s.label,
                onChanged: store.setTaskSort,
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _RoomFilter extends StatelessWidget {
  const _RoomFilter({
    required this.rooms,
    required this.value,
    required this.onChanged,
  });

  final List<Room> rooms;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: AppColors.textSecondary);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.meeting_room_outlined,
            size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'Приміщення:',
            style: muted,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        DropdownButtonHideUnderline(
          child: DropdownButton<String?>(
            value: value,
            dropdownColor: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('Усі')),
              for (final room in rooms)
                DropdownMenuItem<String?>(value: room.id, child: Text(room.name)),
            ],
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
