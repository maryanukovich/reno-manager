import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/layout/app_shell.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/detail_row.dart';
import '../../state/renovation_store.dart';
import '../forms/material_form_screen.dart';
import 'details_helpers.dart';

/// Перегляд будівельного матеріалу.
class MaterialDetailsScreen extends StatelessWidget {
  const MaterialDetailsScreen({super.key, required this.materialId});

  final String materialId;

  static Future<void> open(BuildContext context, String materialId) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.materialDetails),
        builder: (_) => MaterialDetailsScreen(materialId: materialId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RenovationStore>();
    final item = store.materialById(materialId);
    if (item == null) {
      return const NotFoundView(selected: NavItem.materials, title: 'Матеріал');
    }

    return AppShell(
      selected: NavItem.materials,
      title: item.name,
      subtitle: 'Вартість: ${formatMoney(item.total)}',
      actions: detailsActions(
        onEdit: () => MaterialFormScreen.open(context, item: item),
        onDelete: () => confirmAndDelete(
          context,
          title: 'Видалити матеріал?',
          message: 'Матеріал «${item.name}» буде видалено зі списку.',
          action: (s) => s.deleteMaterial(item.id),
          doneMessage: 'Матеріал видалено.',
        ),
      ),
      children: [
        AppCard(
          child: Column(
            children: [
              DetailRow(
                label: 'Кількість',
                value: '${formatQuantity(item.quantity)} ${item.unit}',
              ),
              DetailRow(label: 'Ціна за одиницю', value: formatMoney(item.price)),
              DetailRow(label: 'Загальна вартість', value: formatMoney(item.total)),
            ],
          ),
        ),
      ],
    );
  }
}
