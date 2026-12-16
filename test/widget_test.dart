import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reno_manager/core/navigation/app_routes.dart';
import 'package:reno_manager/core/widgets/app_button.dart';

import 'fakes/fakes.dart';
import 'fakes/pump_app.dart';

void main() {
  testWidgets('Авторизація → реєстрація → авторизація', (tester) async {
    await pumpApp(tester, FakeAuthRepository());

    await tapVisible(tester, find.text('Зареєструватися'));
    expect(find.text('Створіть обліковий запис RenoManager'), findsOneWidget);

    await tapVisible(tester, find.text('Увійти'));
    expect(find.text('Вхід до системи'), findsOneWidget);
  });

  testWidgets('Авторизація → відновлення пароля → повернення', (tester) async {
    await pumpApp(tester, FakeAuthRepository());

    await tapVisible(tester, find.text('Забули пароль?'));
    expect(find.text('Відновлення пароля'), findsOneWidget);

    await tapVisible(tester, find.text('Повернутися до входу'));
    expect(find.text('Вхід до системи'), findsOneWidget);
  });

  testWidgets('Проєкти → деталі → приміщення → ремонтні роботи',
      (tester) async {
    final auth = FakeAuthRepository(signedIn: FakeAuthRepository.mariana);
    await pumpApp(tester, auth, initialRoute: AppRoutes.home);

    await tapVisible(tester, find.text('Мої проєкти').first);
    expect(find.text('Створити проєкт'), findsOneWidget);

    await tapVisible(tester, find.text('Ремонт двокімнатної квартири'));
    expect(find.text('Опис проєкту'), findsOneWidget);

    await tapVisible(tester, find.text('Приміщення').last);
    expect(find.text('Вітальня'), findsOneWidget);

    await tapVisible(tester, find.text('Вітальня'));
    await tapVisible(
      tester,
      find.widgetWithText(AppButton, 'Усі роботи приміщення'),
    );
    expect(find.text('Приміщення: Вітальня'), findsOneWidget);
  });

  testWidgets('Профіль → зміна пароля', (tester) async {
    final auth = FakeAuthRepository(signedIn: FakeAuthRepository.mariana);
    await pumpApp(tester, auth, initialRoute: AppRoutes.home);

    await tapVisible(tester, find.text('Профіль').first);
    expect(find.text('mariana@example.com'), findsOneWidget);

    await tapVisible(tester, find.widgetWithText(AppButton, 'Змінити пароль'));
    expect(find.text('Поточний пароль'), findsOneWidget);
  });

  const routes = [
    AppRoutes.login,
    AppRoutes.register,
    AppRoutes.forgotPassword,
    AppRoutes.home,
    AppRoutes.profile,
    AppRoutes.changePassword,
    AppRoutes.projects,
    AppRoutes.rooms,
    AppRoutes.tasks,
    AppRoutes.expenses,
    AppRoutes.budget,
    AppRoutes.materials,
  ];

  for (final size in const [Size(1280, 800), Size(390, 844)]) {
    testWidgets(
        'Усі екрани відображаються без винятків (${size.width.toInt()} px)',
        (tester) async {
      final auth = FakeAuthRepository(signedIn: FakeAuthRepository.mariana);
      for (final route in routes) {
        await pumpApp(tester, auth, initialRoute: route, size: size);
        expect(tester.takeException(), isNull, reason: 'Маршрут $route');
      }
    });
  }
}
