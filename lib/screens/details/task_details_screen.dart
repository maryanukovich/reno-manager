import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/app_shell.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/detail_row.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_entry_tile.dart';
import '../../core/widgets/photo_gallery.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/repair_task.dart';
import '../../state/renovation_store.dart';
import '../forms/task_form_screen.dart';
import 'details_helpers.dart';
import 'expense_details_screen.dart';

/// Перегляд ремонтної роботи: статус, фотографії та пов’язані витрати.
class TaskDetailsScreen extends StatelessWidget {
  const TaskDetailsScreen({super.key, required this.taskId});

  final String taskId;

  static Future<void> open(BuildContext context, String taskId) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.taskDetails),
        builder: (_) => TaskDetailsScreen(taskId: taskId),
      ),
    );
  }

  Future<void> _setStatus(
    BuildContext context,
    RenovationStore store,
    RepairTask task,
    TaskStatus status,
  ) async {
    if (status == task.status) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await store.saveTask(task.copyWith(status: status));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Не вдалося змінити статус.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RenovationStore>();
    final task = store.taskById(taskId);
    if (task == null) {
      return const NotFoundView(selected: NavItem.tasks, title: 'Ремонтна робота');
    }
    final room = store.roomById(task.roomId);
    final expenses = store.expenses.where((e) => e.taskId == task.id).toList();
    final spent = expenses.fold(0.0, (sum, e) => sum + e.amount);
    final textTheme = Theme.of(context).textTheme;

    return AppShell(
      selected: NavItem.tasks,
      title: task.title,
      subtitle: room?.name ?? '—',
      actions: detailsActions(
        onEdit: () => TaskFormScreen.open(context, task: task),
        onDelete: () => confirmAndDelete(
          context,
          title: 'Видалити роботу?',
          message: 'Роботу «${task.title}» буде видалено. Пов’язані витрати '
              'залишаться без прив’язки до роботи.',
          action: (s) => s.deleteTask(task.id),
          doneMessage: 'Роботу видалено.',
        ),
      ),
      children: [
        AppCard(
          child: Column(
            children: [
              DetailRow(label: 'Статус', value: task.status.label),
              DetailRow(label: 'Приміщення', value: room?.name ?? '—'),
              DetailRow(label: 'Етап', value: task.stage),
              DetailRow(
                label: 'Строки',
                value:
                    '${formatDate(task.startDate)} – ${formatDate(task.endDate)}',
              ),
              DetailRow(label: 'Опис', value: task.description),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Змінити статус',
                style:
                    textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in TaskStatus.values)
                    ChoiceChip(
                      label: Text(status.label),
                      selected: task.status == status,
                      showCheckmark: false,
                      selectedColor: taskStatusColor(status),
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: AppColors.border),
                      labelStyle: TextStyle(
                        color: task.status == status
                            ? AppColors.onAccent
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onSelected: (_) =>
                          _setStatus(context, store, task, status),
                    ),
                ],
              ),
            ],
          ),
        ),
        PhotoGallery(taskId: task.id),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(title: 'Витрати на роботу: ${formatMoney(spent)}'),
            const SizedBox(height: 8),
            if (expenses.isEmpty)
              const EmptyState(message: 'До цієї роботи ще не прив’язано витрат.')
            else
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < expenses.length; i++) ...[
                      if (i > 0) const Divider(),
                      InkWell(
                        onTap: () =>
                            ExpenseDetailsScreen.open(context, expenses[i].id),
                        child: ListEntryTile(
                          title: expenses[i].title,
                          meta: [
                            expenses[i].category,
                            formatDate(expenses[i].date),
                          ],
                          trailing: formatMoney(expenses[i].amount),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
