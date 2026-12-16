import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/app_shell.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/filter_chips.dart';
import '../../core/widgets/list_entry_tile.dart';
import '../../core/widgets/sort_menu.dart';
import '../../core/widgets/stat_card.dart';
import '../../core/widgets/store_guard.dart';
import '../../models/catalogs.dart';
import '../../models/expense.dart';
import '../../models/renovation_settings.dart';
import '../../state/renovation_store.dart';
import '../details/expense_details_screen.dart';
import '../forms/expense_form_screen.dart';
import '../forms/project_form_screen.dart';

/// Облік витрат поточного проєкту: фільтр за категорією та сортування.
class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RenovationStore>();
    final placeholder = StoreGuard.placeholder(
      context,
      store,
      onCreateProject: () => ProjectFormScreen.open(context),
    );
    final expenses = placeholder == null
        ? store.filteredExpenses(category: _category)
        : const <Expense>[];

    return AppShell(
      selected: NavItem.expenses,
      title: 'Витрати',
      subtitle: store.activeProject?.name,
      actions: [
        AppButton(
          label: 'Додати витрату',
          icon: Icons.add,
          expanded: false,
          onPressed:
              placeholder == null ? () => ExpenseFormScreen.open(context) : null,
        ),
      ],
      slivers: [
        if (placeholder != null)
          SliverToBoxAdapter(child: placeholder)
        else if (expenses.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(message: 'Витрат за вибраними умовами немає.'),
          )
        else
          SliverList.separated(
            itemCount: expenses.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final expense = expenses[index];
              final task = store.taskById(expense.taskId);
              return AppCard(
                padding: EdgeInsets.zero,
                onTap: () => ExpenseDetailsScreen.open(context, expense.id),
                child: ListEntryTile(
                  title: expense.title,
                  subtitle: expense.description,
                  meta: [
                    expense.category,
                    formatDate(expense.date),
                    if (task != null) 'Робота: ${task.title}',
                  ],
                  trailing: formatMoney(expense.amount),
                ),
              );
            },
          ),
      ],
      children: [
        if (placeholder == null) ...[
          StatCard(
            label: 'Загальна сума витрат',
            value: formatMoney(store.spent),
            icon: Icons.receipt_long_outlined,
            caption: 'Записів: ${store.expenses.length}',
          ),
          FilterChipsRow<String>(
            options: Catalogs.expenseCategories,
            selected: _category,
            labelOf: (c) => c,
            onSelected: (c) => setState(() => _category = c),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: SortMenu<ExpenseSort>(
              value: store.settings.expenseSort,
              options: ExpenseSort.values,
              labelOf: (s) => s.label,
              onChanged: store.setExpenseSort,
            ),
          ),
        ],
      ],
    );
  }
}
