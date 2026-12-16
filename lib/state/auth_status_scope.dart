import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'auth_notifier.dart';

/// Під час відкриття екрана скидає результат попередньої операції автентифікації,
/// щоб старе повідомлення про помилку не з’являлося на новому екрані.
class AuthStatusScope extends StatefulWidget {
  const AuthStatusScope({super.key, required this.child});

  final Widget child;

  @override
  State<AuthStatusScope> createState() => _AuthStatusScopeState();
}

class _AuthStatusScopeState extends State<AuthStatusScope> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthNotifier>().resetStatus();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
