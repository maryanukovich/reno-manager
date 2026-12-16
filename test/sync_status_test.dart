import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reno_manager/core/widgets/sync_banner.dart';
import 'package:reno_manager/data/sync_status.dart';

void main() {
  setUp(SyncStatus.reset);

  group('writeOrQueue', () {
    test('вчасне підтвердження: нічого не ставиться в чергу', () async {
      await writeOrQueue(Future<void>.value());
      expect(SyncStatus.pending.value, 0);
    });

    test('немає зв’язку: запис вважається збереженим і стає очікуючим',
        () async {
      final completer = Completer<void>();
      await writeOrQueue(completer.future,
          wait: const Duration(milliseconds: 10));
      expect(SyncStatus.pending.value, 1);

      // Зв’язок відновився: сервер підтвердив запис.
      completer.complete();
      await Future<void>.delayed(Duration.zero);
      expect(SyncStatus.pending.value, 0);
      expect(SyncStatus.error.value, isNull);
    });

    test('відкладений запис відхилено сервером: помилка в SyncStatus',
        () async {
      final completer = Completer<void>();
      await writeOrQueue(completer.future,
          wait: const Duration(milliseconds: 10));
      completer.completeError('permission-denied');
      await Future<void>.delayed(Duration.zero);
      expect(SyncStatus.pending.value, 0);
      expect(SyncStatus.error.value, contains('permission-denied'));
    });

    test('помилка, що прийшла вчасно, передається далі', () async {
      expect(
        writeOrQueue(Future<void>.error(StateError('denied'))),
        throwsStateError,
      );
    });
  });

  group('SyncBanner', () {
    Future<void> pump(WidgetTester tester) => tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SyncBanner())));

    testWidgets('нічого не показує, коли все синхронізовано', (tester) async {
      await pump(tester);
      expect(find.byIcon(Icons.cloud_off_outlined), findsNothing);
    });

    testWidgets('показує повідомлення про офлайн і кількість змін',
        (tester) async {
      SyncStatus.pending.value = 2;
      await pump(tester);
      expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
      expect(find.textContaining('(2)'), findsOneWidget);
    });

    testWidgets('показує помилку синхронізації й дозволяє її закрити',
        (tester) async {
      SyncStatus.error.value = 'Не вдалося синхронізувати зміну: X';
      await pump(tester);
      expect(find.textContaining('Не вдалося синхронізувати'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      expect(find.textContaining('Не вдалося синхронізувати'), findsNothing);
    });
  });
}
