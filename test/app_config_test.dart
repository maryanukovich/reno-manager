import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reno_manager/core/config/app_config.dart';
import 'package:reno_manager/core/navigation/app_routes.dart';

import 'fakes/fakes.dart';
import 'fakes/pump_app.dart';

/// Тести виконуються без --dart-define, тож діє конфігурація за замовчуванням
/// (середовище dev). Збірка prod перевіряється в CI (config/prod.json).
void main() {
  group('AppConfig', () {
    test('за замовчуванням застосунок працює в середовищі dev', () {
      expect(AppConfig.appEnv, 'development');
      expect(AppConfig.isProduction, isFalse);
      expect(AppConfig.appName, 'RenoManager DEV');
      expect(AppConfig.enableLogging, isTrue);
    });
  });

  group('Відмінності середовищ в інтерфейсі', () {
    testWidgets('у dev показується стрічка DEV', (tester) async {
      await pumpApp(tester, FakeAuthRepository());
      expect(find.byType(Banner), findsWidgets);
    });

    testWidgets('профіль показує поточне середовище', (tester) async {
      final auth = FakeAuthRepository(signedIn: FakeAuthRepository.mariana);
      await pumpApp(tester, auth, initialRoute: AppRoutes.profile);
      await tester.pumpAndSettle();
      final text = tester.widget<Text>(find.byKey(const Key('env-info')));
      expect(text.data, contains('development'));
    });
  });
}
