import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/app_shell.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_entry_tile.dart';
import '../../core/widgets/sort_menu.dart';
import '../../core/widgets/stat_card.dart';
import '../../core/widgets/store_guard.dart';
import '../../models/material_item.dart';
import '../../models/renovation_settings.dart';
import '../../state/renovation_store.dart';
import '../details/material_details_screen.dart';
import '../forms/material_form_screen.dart';
import '../forms/project_form_screen.dart';

/// Матеріали поточного проєкту із сортуванням (за назвою або вартістю).
class MaterialsScreen extends StatelessWidget {
  const MaterialsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RenovationStore>();
    final placeholder = StoreGuard.placeholder(
      context,
      store,
      onCreateProject: () => ProjectFormScreen.open(context),
    );
    final items = placeholder == null ? store.sortedMaterials() : const <MaterialItem>[];
    final total = items.fold(0.0, (sum, m) => sum + m.total);

    return AppShell(
      selected: NavItem.materials,
      title: 'Матеріали',
      subtitle: store.activeProject?.name,
      actions: [
        AppButton(
          label: 'Додати матеріал',
          icon: Icons.add,
          expanded: false,
          onPressed:
              placeholder == null ? () => MaterialFormScreen.open(context) : null,
        ),
      ],
      slivers: [
        if (placeholder != null)
          SliverToBoxAdapter(child: placeholder)
        else if (items.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(message: 'Матеріалів ще немає.'),
          )
        else
          SliverList.separated(
            itemCount: items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = items[index];
              return AppCard(
                padding: EdgeInsets.zero,
                onTap: () => MaterialDetailsScreen.open(context, item.id),
                child: ListEntryTile(
                  title: item.name,
                  meta: [
                    '${formatQuantity(item.quantity)} ${item.unit}',
                    'Ціна: ${formatMoney(item.price)}',
                  ],
                  trailing: formatMoney(item.total),
                ),
              );
            },
          ),
      ],
      children: [
        if (placeholder == null) ...[
          StatCard(
            label: 'Загальна вартість матеріалів',
            value: formatMoney(total),
            icon: Icons.inventory_2_outlined,
            caption: 'Позицій: ${items.length}',
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: SortMenu<MaterialSort>(
              value: store.settings.materialSort,
              options: MaterialSort.values,
              labelOf: (s) => s.label,
              onChanged: store.setMaterialSort,
            ),
          ),
        ],
      ],
    );
  }
}
