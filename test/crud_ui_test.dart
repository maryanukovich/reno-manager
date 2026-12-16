import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:reno_manager/core/navigation/app_routes.dart';
import 'package:reno_manager/core/widgets/app_button.dart';
import 'package:reno_manager/core/widgets/repair_task_card.dart';
import 'package:reno_manager/state/renovation_store.dart';

import 'fakes/fakes.dart';
import 'fakes/pump_app.dart';

RenovationStore storeOf(WidgetTester tester) =>
    Provider.of<RenovationStore>(
      tester.element(find.byType(Scaffold).first),
      listen: false,
    );

void main() {
  Finder button(String label) => find.widgetWithText(AppButton, label);

  FakeAuthRepository signedIn() =>
      FakeAuthRepository(signedIn: FakeAuthRepository.mariana);

  testWidgets('форма приміщення: порожні поля показують помилки валідації',
      (tester) async {
    await pumpApp(tester, signedIn(), initialRoute: AppRoutes.rooms);

    await tapVisible(tester, button('Додати приміщення'));
    expect(find.text('Нове приміщення'), findsOneWidget);

    await tapVisible(tester, button('Зберегти'));
    expect(find.text('Введіть назву приміщення'), findsOneWidget);
    expect(find.text('Введіть площу'), findsOneWidget);
  });

  testWidgets('форма приміщення: некоректна площа відхиляється',
      (tester) async {
    await pumpApp(tester, signedIn(), initialRoute: AppRoutes.rooms);

    await tapVisible(tester, button('Додати приміщення'));
    await tester.enterText(fieldAt(0), 'Комора');
    await tester.enterText(fieldAt(1), '-5');
    await tapVisible(tester, button('Зберегти'));

    expect(find.text('Значення має бути більшим за нуль'), findsOneWidget);
  });

  testWidgets('створення приміщення додає його до стану', (tester) async {
    await pumpApp(tester, signedIn(), initialRoute: AppRoutes.rooms);
    final before = storeOf(tester).rooms.length;

    await tapVisible(tester, button('Додати приміщення'));
    await tester.enterText(fieldAt(0), 'Комора');
    await tester.enterText(fieldAt(1), '4,5');
    await tapVisible(tester, button('Зберегти'));

    final store = storeOf(tester);
    expect(store.rooms.length, before + 1);
    expect(store.rooms.last.name, 'Комора');
    expect(store.rooms.last.area, 4.5);
    expect(find.text('Приміщення додано.'), findsOneWidget);
  });

  testWidgets('фільтр робіт за статусом', (tester) async {
    await pumpApp(tester, signedIn(), initialRoute: AppRoutes.tasks);

    await tapVisible(tester, find.widgetWithText(ChoiceChip, 'Виконано'));

    final cards = find.byType(RepairTaskCard);
    expect(cards, findsWidgets);
    expect(
      find.descendant(of: cards, matching: find.text('Заплановано')),
      findsNothing,
    );
    expect(
      find.descendant(of: cards, matching: find.text('У процесі')),
      findsNothing,
    );
  });

  testWidgets('видалення матеріалу з підтвердженням', (tester) async {
    await pumpApp(tester, signedIn(), initialRoute: AppRoutes.materials);
    final before = storeOf(tester).materials.length;

    await tapVisible(tester, find.text('Штукатурна суміш'));
    await tapVisible(tester, button('Видалити'));
    expect(find.text('Видалити матеріал?'), findsOneWidget);

    await tapVisible(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Видалити'),
      ),
    );

    expect(storeOf(tester).materials.length, before - 1);
    expect(find.text('Матеріал видалено.'), findsOneWidget);
  });

  testWidgets('скасування видалення нічого не змінює', (tester) async {
    await pumpApp(tester, signedIn(), initialRoute: AppRoutes.materials);
    final before = storeOf(tester).materials.length;

    await tapVisible(tester, find.text('Штукатурна суміш'));
    await tapVisible(tester, button('Видалити'));
    await tapVisible(tester, find.text('Скасувати'));

    expect(storeOf(tester).materials.length, before);
  });

  testWidgets('редагування проєкту змінює назву', (tester) async {
    await pumpApp(tester, signedIn(), initialRoute: AppRoutes.projects);

    await tapVisible(tester, find.text('Ремонт двокімнатної квартири'));
    await tapVisible(tester, button('Редагувати'));
    expect(find.text('Редагування проєкту'), findsOneWidget);

    await tester.enterText(fieldAt(0), 'Ремонт трикімнатної квартири');
    await tapVisible(tester, button('Зберегти'));

    expect(find.text('Ремонт трикімнатної квартири'), findsWidgets);
    expect(storeOf(tester).activeProject?.name, 'Ремонт трикімнатної квартири');
  });
}
