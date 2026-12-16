import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_card.dart';

/// Показується, якщо firebase_options.dart ще не створено командою
/// `flutterfire configure` (містить значення-заглушки).
class FirebaseSetupApp extends StatelessWidget {
  const FirebaseSetupApp({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MaterialApp(
      title: 'RenoManager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Firebase ще не налаштовано',
                      style: textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Файл lib/firebase_options.dart містить заглушки. '
                      'У корені проєкту виконайте:',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 12),
                    const SelectableText(
                      'dart pub global activate flutterfire_cli\n'
                      'flutterfire configure --platforms=web',
                      style: TextStyle(fontFamily: 'monospace'),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Потім у Firebase Console ввімкніть Authentication → '
                      'Email/Password і перезапустіть застосунок.',
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
