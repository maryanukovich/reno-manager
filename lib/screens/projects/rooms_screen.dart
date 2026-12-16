import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/app_shell.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/icon_label.dart';
import '../../core/widgets/store_guard.dart';
import '../../models/room.dart';
import '../../state/renovation_store.dart';
import '../details/room_details_screen.dart';
import '../forms/project_form_screen.dart';
import '../forms/room_form_screen.dart';

/// Приміщення поточного проєкту. Список — сітка (SliverGrid) у CustomScrollView
/// з адаптивною кількістю колонок.
class RoomsScreen extends StatelessWidget {
  const RoomsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RenovationStore>();
    final placeholder = StoreGuard.placeholder(
      context,
      store,
      onCreateProject: () => ProjectFormScreen.open(context),
    );
    final rooms = store.rooms;

    return AppShell(
      selected: NavItem.rooms,
      title: 'Приміщення',
      subtitle: store.activeProject?.name,
      actions: [
        AppButton(
          label: 'Додати приміщення',
          icon: Icons.add,
          expanded: false,
          onPressed: placeholder == null
              ? () => RoomFormScreen.open(context)
              : null,
        ),
      ],
      slivers: [
        if (placeholder != null)
          SliverToBoxAdapter(child: placeholder)
        else if (rooms.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(message: 'У цьому проєкті ще немає приміщень.'),
          )
        else
          SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 520,
              mainAxisExtent: 176,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: rooms.length,
            itemBuilder: (context, index) => _RoomCard(
              room: rooms[index],
              taskCount: store.tasks.where((t) => t.roomId == rooms[index].id).length,
            ),
          ),
      ],
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({required this.room, required this.taskCount});

  final Room room;
  final int taskCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);

    return AppCard(
      onTap: () => RoomDetailsScreen.open(context, room.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            room.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(room.type, style: muted),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              IconLabel(
                icon: Icons.straighten_outlined,
                text: '${room.area.toStringAsFixed(room.area % 1 == 0 ? 0 : 1)} м²',
              ),
              IconLabel(
                icon: Icons.construction_outlined,
                text: 'Робіт: $taskCount',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Text(
              room.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
