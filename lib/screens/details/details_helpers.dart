import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/layout/app_shell.dart';
import '../../state/renovation_store.dart';

/// Кнопки «Редагувати» та «Видалити» для екранів перегляду.
List<Widget> detailsActions({
  required VoidCallback onEdit,
  required VoidCallback onDelete,
}) =>
    [
      AppButton(
        label: 'Редагувати',
        icon: Icons.edit_outlined,
        variant: AppButtonVariant.outlined,
        expanded: false,
        onPressed: onEdit,
      ),
      AppButton(
        label: 'Видалити',
        icon: Icons.delete_outline,
        variant: AppButtonVariant.danger,
        expanded: false,
        onPressed: onDelete,
      ),
    ];

/// Підтверджує видалення, виконує його через [action] і закриває екран.
/// У разі помилки показує повідомлення та залишає користувача на екрані.
Future<void> confirmAndDelete(
  BuildContext context, {
  required String title,
  required String message,
  required Future<void> Function(RenovationStore store) action,
  required String doneMessage,
}) async {
  final store = context.read<RenovationStore>();
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await confirmAction(context, title: title, message: message);
  if (!confirmed) return;
  try {
    await action(store);
  } catch (_) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Не вдалося видалити. Спробуйте ще раз.')),
      );
    return;
  }
  navigator.pop();
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(doneMessage)));
}

/// Екран «запис не знайдено» (наприклад, після видалення з іншого місця).
class NotFoundView extends StatelessWidget {
  const NotFoundView({super.key, required this.selected, required this.title});

  final NavItem selected;
  final String title;

  @override
  Widget build(BuildContext context) {
    return AppShell(
      selected: selected,
      title: title,
      children: const [AppCard(child: Text('Запис не знайдено або його видалено.'))],
    );
  }
}
