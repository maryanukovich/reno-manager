import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/app_shell.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/detail_row.dart';
import '../../state/renovation_store.dart';
import '../forms/expense_form_screen.dart';
import 'details_helpers.dart';
import 'task_details_screen.dart';

/// Перегляд витрати.
class ExpenseDetailsScreen extends StatelessWidget {
  const ExpenseDetailsScreen({super.key, required this.expenseId});

  final String expenseId;

  static Future<void> open(BuildContext context, String expenseId) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.expenseDetails),
        builder: (_) => ExpenseDetailsScreen(expenseId: expenseId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RenovationStore>();
    final expense = store.expenseById(expenseId);
    if (expense == null) {
      return const NotFoundView(selected: NavItem.expenses, title: 'Витрата');
    }
    final task = store.taskById(expense.taskId);

    return AppShell(
      selected: NavItem.expenses,
      title: expense.title,
      subtitle: formatMoney(expense.amount),
      actions: detailsActions(
        onEdit: () => ExpenseFormScreen.open(context, expense: expense),
        onDelete: () => confirmAndDelete(
          context,
          title: 'Видалити витрату?',
          message: 'Витрату «${expense.title}» на суму '
              '${formatMoney(expense.amount)} буде видалено.',
          action: (s) => s.deleteExpense(expense.id),
          doneMessage: 'Витрату видалено.',
        ),
      ),
      children: [
        AppCard(
          child: Column(
            children: [
              DetailRow(label: 'Сума', value: formatMoney(expense.amount)),
              DetailRow(label: 'Категорія', value: expense.category),
              DetailRow(label: 'Дата', value: formatDate(expense.date)),
              DetailRow(label: 'Опис', value: expense.description),
              DetailRow(label: 'Робота', value: task?.title ?? 'Без прив’язки'),
            ],
          ),
        ),
        if (task != null)
          AppButton(
            label: 'Відкрити пов’язану роботу',
            icon: Icons.construction_outlined,
            variant: AppButtonVariant.outlined,
            expanded: false,
            onPressed: () => TaskDetailsScreen.open(context, task.id),
          ),
      ],
    );
  }
}
