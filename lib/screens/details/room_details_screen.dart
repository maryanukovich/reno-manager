import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/app_shell.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/detail_row.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/photo_gallery.dart';
import '../../core/widgets/repair_task_card.dart';
import '../../core/widgets/section_header.dart';
import '../../state/renovation_store.dart';
import '../forms/room_form_screen.dart';
import '../forms/task_form_screen.dart';
import '../projects/tasks_screen.dart';
import 'details_helpers.dart';
import 'task_details_screen.dart';

/// Перегляд приміщення: дані, фотографії з хмарного сховища та ремонтні роботи в ньому.
class RoomDetailsScreen extends StatelessWidget {
  const RoomDetailsScreen({super.key, required this.roomId});

  final String roomId;

  static Future<void> open(BuildContext context, String roomId) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.roomDetails),
        builder: (_) => RoomDetailsScreen(roomId: roomId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RenovationStore>();
    final room = store.roomById(roomId);
    if (room == null) {
      return const NotFoundView(selected: NavItem.rooms, title: 'Приміщення');
    }
    final tasks = store.tasks.where((t) => t.roomId == room.id).toList();

    return AppShell(
      selected: NavItem.rooms,
      title: room.name,
      subtitle: room.type,
      actions: detailsActions(
        onEdit: () => RoomFormScreen.open(context, room: room),
        onDelete: () => confirmAndDelete(
          context,
          title: 'Видалити приміщення?',
          message: 'Приміщення «${room.name}» і ${tasks.length} пов’язаних робіт '
              'буде видалено. Витрати цих робіт залишаться без прив’язки.',
          action: (s) => s.deleteRoom(room.id),
          doneMessage: 'Приміщення видалено.',
        ),
      ),
      children: [
        AppCard(
          child: Column(
            children: [
              DetailRow(label: 'Тип', value: room.type),
              DetailRow(
                label: 'Площа',
                value: '${room.area.toStringAsFixed(room.area % 1 == 0 ? 0 : 1)} м²',
              ),
              DetailRow(label: 'Опис', value: room.description),
            ],
          ),
        ),
        PhotoGallery(roomId: room.id),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: 'Ремонтні роботи (${tasks.length})',
              actionLabel: 'Додати',
              onAction: () => TaskFormScreen.open(context, roomId: room.id),
            ),
            const SizedBox(height: 8),
            if (tasks.isEmpty)
              const EmptyState(message: 'У цьому приміщенні ще немає робіт.')
            else
              for (final task in tasks) ...[
                RepairTaskCard(
                  task: task,
                  roomName: room.name,
                  onTap: () => TaskDetailsScreen.open(context, task.id),
                ),
                const SizedBox(height: 12),
              ],
            const SizedBox(height: 4),
            AppButton(
              label: 'Усі роботи приміщення',
              icon: Icons.construction_outlined,
              variant: AppButtonVariant.outlined,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  settings: const RouteSettings(name: AppRoutes.roomTasks),
                  builder: (_) => TasksScreen(room: room),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
