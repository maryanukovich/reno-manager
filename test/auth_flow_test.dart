import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reno_manager/core/navigation/app_routes.dart';
import 'package:reno_manager/core/widgets/app_button.dart';

import 'fakes/fakes.dart';
import 'fakes/pump_app.dart';

void main() {
  Finder button(String label) => find.widgetWithText(AppButton, label);

  group('Вхід', () {
    testWidgets('успішний вхід відкриває головну сторінку', (tester) async {
      final auth = FakeAuthRepository();
      final analytics = RecordingAnalyticsService();
      await pumpApp(tester, auth, analytics: analytics);

      await tester.enterText(fieldAt(0), 'mariana@example.com');
      await tester.enterText(fieldAt(1), 'Password1');
      await tapVisible(tester, button('Увійти'));

      expect(find.text('Вітаю, Мар’яна!'), findsOneWidget);
      expect(auth.calls, ['signIn']);
      expect(analytics.events, ['login']);
    });

    testWidgets('неправильний пароль показує повідомлення про помилку',
        (tester) async {
      final auth = FakeAuthRepository();
      await pumpApp(tester, auth);

      await tester.enterText(fieldAt(0), 'mariana@example.com');
      await tester.enterText(fieldAt(1), 'WrongPass1');
      await tapVisible(tester, button('Увійти'));

      expect(find.textContaining('Не вдалося увійти'), findsOneWidget);
      expect(find.text('Вхід до системи'), findsOneWidget);
    });

    testWidgets('порожня форма показує помилки валідації без запиту',
        (tester) async {
      final auth = FakeAuthRepository();
      await pumpApp(tester, auth);

      await tapVisible(tester, button('Увійти'));

      expect(find.text('Введіть електронну пошту'), findsOneWidget);
      expect(find.text('Введіть пароль'), findsOneWidget);
      expect(auth.calls, isEmpty);
    });

    testWidgets('під час запиту кнопка заблокована, повторного надсилання немає',
        (tester) async {
      final auth =
          FakeAuthRepository(delay: const Duration(milliseconds: 300));
      await pumpApp(tester, auth);

      await tester.enterText(fieldAt(0), 'mariana@example.com');
      await tester.enterText(fieldAt(1), 'Password1');
      await tester.tap(button('Увійти'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(button('Увійти'), warnIfMissed: false);
      await tester.pump();

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(auth.calls, ['signIn']);
      expect(find.text('Вітаю, Мар’яна!'), findsOneWidget);
    });
  });

  group('Реєстрація', () {
    testWidgets('порожня форма показує помилки валідації', (tester) async {
      final auth = FakeAuthRepository();
      await pumpApp(tester, auth, initialRoute: AppRoutes.register);

      await tapVisible(tester, button('Зареєструватися'));

      expect(find.text('Введіть ім’я'), findsOneWidget);
      expect(find.text('Введіть електронну пошту'), findsOneWidget);
      expect(find.text('Введіть пароль'), findsOneWidget);
      expect(find.text('Підтвердіть пароль'), findsOneWidget);
      expect(auth.calls, isEmpty);
    });

    testWidgets('різні паролі не проходять валідацію', (tester) async {
      final auth = FakeAuthRepository();
      await pumpApp(tester, auth, initialRoute: AppRoutes.register);

      await tester.enterText(fieldAt(0), 'Олена');
      await tester.enterText(fieldAt(1), 'olena@example.com');
      await tester.enterText(fieldAt(2), 'Password1');
      await tester.enterText(fieldAt(3), 'Password2');
      await tapVisible(tester, button('Зареєструватися'));

      expect(find.text('Паролі не збігаються'), findsOneWidget);
      expect(auth.calls, isEmpty);
    });

    testWidgets('успішна реєстрація відкриває головну сторінку',
        (tester) async {
      final auth = FakeAuthRepository();
      final analytics = RecordingAnalyticsService();
      await pumpApp(tester, auth,
          analytics: analytics, initialRoute: AppRoutes.register);

      await tester.enterText(fieldAt(0), 'Олена');
      await tester.enterText(fieldAt(1), 'olena@example.com');
      await tester.enterText(fieldAt(2), 'Password1');
      await tester.enterText(fieldAt(3), 'Password1');
      await tapVisible(tester, button('Зареєструватися'));

      expect(find.text('Вітаю, Олена!'), findsOneWidget);
      expect(auth.calls, ['signUp']);
      expect(analytics.events, ['sign_up']);
    });

    testWidgets('зайнята пошта показує помилку сервера', (tester) async {
      final auth = FakeAuthRepository();
      await pumpApp(tester, auth, initialRoute: AppRoutes.register);

      await tester.enterText(fieldAt(0), 'Олена');
      await tester.enterText(fieldAt(1), 'mariana@example.com');
      await tester.enterText(fieldAt(2), 'Password1');
      await tester.enterText(fieldAt(3), 'Password1');
      await tapVisible(tester, button('Зареєструватися'));

      expect(find.textContaining('вже існує'), findsOneWidget);
    });
  });

  group('Відновлення пароля', () {
    testWidgets('некоректна пошта не надсилається', (tester) async {
      final auth = FakeAuthRepository();
      await pumpApp(tester, auth, initialRoute: AppRoutes.forgotPassword);

      await tester.enterText(fieldAt(0), 'abc');
      await tapVisible(tester, button('Надіслати інструкцію'));

      expect(find.textContaining('Введіть коректну пошту'), findsOneWidget);
      expect(auth.calls, isEmpty);
    });

    testWidgets('успішний запит показує повідомлення', (tester) async {
      final auth = FakeAuthRepository();
      final analytics = RecordingAnalyticsService();
      await pumpApp(tester, auth,
          analytics: analytics, initialRoute: AppRoutes.forgotPassword);

      await tester.enterText(fieldAt(0), 'mariana@example.com');
      await tapVisible(tester, button('Надіслати інструкцію'));

      expect(find.textContaining('надіслано лист'), findsOneWidget);
      expect(analytics.events, ['password_reset_requested']);
    });

    testWidgets('невідома пошта показує помилку', (tester) async {
      final auth = FakeAuthRepository();
      await pumpApp(tester, auth, initialRoute: AppRoutes.forgotPassword);

      await tester.enterText(fieldAt(0), 'nobody@example.com');
      await tapVisible(tester, button('Надіслати інструкцію'));

      expect(find.textContaining('не знайдено'), findsOneWidget);
    });
  });

  group('Сеанс', () {
    testWidgets('збережений сеанс відновлюється: відкривається головна',
        (tester) async {
      final auth = FakeAuthRepository(signedIn: FakeAuthRepository.mariana);
      await pumpApp(tester, auth);

      expect(find.text('Вітаю, Мар’яна!'), findsOneWidget);
    });

    testWidgets('без входу закритий екран недоступний', (tester) async {
      final auth = FakeAuthRepository();
      await pumpApp(tester, auth, initialRoute: AppRoutes.home);

      expect(find.text('Вхід до системи'), findsOneWidget);
      expect(find.text('Вітаю, Мар’яна!'), findsNothing);
    });

    testWidgets('вихід повертає на екран входу', (tester) async {
      final auth = FakeAuthRepository(signedIn: FakeAuthRepository.mariana);
      final analytics = RecordingAnalyticsService();
      await pumpApp(tester, auth,
          analytics: analytics, initialRoute: AppRoutes.profile);

      await tapVisible(tester, button('Вийти з облікового запису'));

      expect(find.text('Вхід до системи'), findsOneWidget);
      expect(auth.currentUser, isNull);
      expect(analytics.events, ['sign_out']);
    });
  });

  group('Профіль', () {
    testWidgets('показує дані користувача', (tester) async {
      final auth = FakeAuthRepository(signedIn: FakeAuthRepository.mariana);
      await pumpApp(tester, auth, initialRoute: AppRoutes.profile);

      expect(find.text('Мар’яна'), findsOneWidget);
      expect(find.text('mariana@example.com'), findsOneWidget);
    });

    testWidgets('редагування змінює ім’я', (tester) async {
      final auth = FakeAuthRepository(signedIn: FakeAuthRepository.mariana);
      final analytics = RecordingAnalyticsService();
      await pumpApp(tester, auth,
          analytics: analytics, initialRoute: AppRoutes.profile);

      await tapVisible(tester, button('Редагувати профіль'));
      final nameField = find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextFormField),
          )
          .first;
      await tester.enterText(nameField, 'Оксана');
      await tapVisible(tester, button('Зберегти'));

      expect(find.text('Оксана'), findsOneWidget);
      expect(auth.calls, ['updateProfile']);
      expect(analytics.events, ['profile_updated']);
    });
  });

  group('Зміна пароля', () {
    Future<void> fill(WidgetTester tester, String current, String next,
        [String? confirm]) async {
      await tester.enterText(fieldAt(0), current);
      await tester.enterText(fieldAt(1), next);
      await tester.enterText(fieldAt(2), confirm ?? next);
      await tapVisible(tester, button('Підтвердити зміну'));
    }

    testWidgets('успішна зміна пароля', (tester) async {
      final auth = FakeAuthRepository(signedIn: FakeAuthRepository.mariana);
      final analytics = RecordingAnalyticsService();
      await pumpApp(tester, auth,
          analytics: analytics, initialRoute: AppRoutes.changePassword);

      await fill(tester, 'Password1', 'NewPassw0rd');

      expect(find.textContaining('Використовуйте'), findsOneWidget);
      expect(auth.accounts['mariana@example.com'], 'NewPassw0rd');
      expect(analytics.events, ['password_changed']);
    });

    testWidgets('неправильний поточний пароль', (tester) async {
      final auth = FakeAuthRepository(signedIn: FakeAuthRepository.mariana);
      await pumpApp(tester, auth, initialRoute: AppRoutes.changePassword);

      await fill(tester, 'Wrong1234', 'NewPassw0rd');

      expect(find.textContaining('введено неправильно'), findsOneWidget);
    });

    testWidgets('новий пароль не збігається з підтвердженням', (tester) async {
      final auth = FakeAuthRepository(signedIn: FakeAuthRepository.mariana);
      await pumpApp(tester, auth, initialRoute: AppRoutes.changePassword);

      await fill(tester, 'Password1', 'NewPassw0rd', 'Other1234');

      expect(find.text('Паролі не збігаються'), findsOneWidget);
      expect(auth.calls, isEmpty);
    });

    testWidgets('новий пароль має відрізнятися від поточного', (tester) async {
      final auth = FakeAuthRepository(signedIn: FakeAuthRepository.mariana);
      await pumpApp(tester, auth, initialRoute: AppRoutes.changePassword);

      await fill(tester, 'Password1', 'Password1');

      expect(
        find.text('Новий пароль має відрізнятися від поточного'),
        findsOneWidget,
      );
    });

    testWidgets('потреба повторного входу', (tester) async {
      final auth = FakeAuthRepository(signedIn: FakeAuthRepository.mariana)
        ..simulateRecentLoginRequired = true;
      await pumpApp(tester, auth, initialRoute: AppRoutes.changePassword);

      await fill(tester, 'Password1', 'NewPassw0rd');

      expect(find.textContaining('повторно увійти'), findsOneWidget);
      expect(find.text('Вийти та увійти знову'), findsOneWidget);
    });
  });
}
