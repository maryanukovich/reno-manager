# Налаштування Firebase та Sentry для RenoManager (лабораторна робота №4)

Ці кроки потрібно виконати один раз на вашому комп’ютері: вони створюють
**ваш** проєкт Firebase і не можуть бути виконані за вас.

## 1. Firebase-проєкт

1. Відкрийте <https://console.firebase.google.com> → **Add project** (назва, наприклад, `reno-manager`).
   Під час створення залиште ввімкненим **Google Analytics** (потрібен для Analytics).
2. **Build → Authentication → Get started → Sign-in method → Email/Password → Enable → Save.**
   Це основний (і єдиний потрібний за вимогами лабораторної №2) спосіб входу.
   Соціальні провайдери у специфікації не передбачені, тому зв’язування кількох способів входу не потрібне.
3. (Для листів відновлення пароля) **Authentication → Templates → Password reset** — за потреби змініть мову листа на українську.

## 2. Інструменти та конфігурація

```bash
npm install -g firebase-tools        # Firebase CLI (потрібен Node.js)
firebase login
dart pub global activate flutterfire_cli
```

У корені Flutter-проєкту:

```bash
flutter pub get
flutterfire configure --platforms=web
```

Оберіть свій Firebase-проєкт. Команда **перезапише** `lib/firebase_options.dart`
(у репозиторії лежить лише шаблон-заглушка) і створить `firebase.json`.

## 3. Sentry (аналог Crashlytics для Web)

Firebase Crashlytics не підтримує Web, тому звіти про помилки надсилаються до Sentry.

1. Зареєструйтеся на <https://sentry.io>, створіть проєкт з платформою **Flutter**.
2. Скопіюйте **DSN** (Settings → Projects → ваш проєкт → Client Keys).
3. Запускайте застосунок з DSN (DSN не зберігається в коді):

```bash
flutter run -d chrome --dart-define=SENTRY_DSN=https://<ключ>@<org>.ingest.sentry.io/<id>
```

4. У застосунку: **Профіль → Діагностика → «Згенерувати тестову помилку»**.
   Через кілька секунд помилка з’явиться в Sentry → **Issues**.

## 4. Запуск і перевірка

```bash
flutter analyze
flutter test
flutter run -d chrome --dart-define=SENTRY_DSN=...
```

- **Analytics:** Firebase Console → Analytics → **DebugView** (події `login`, `sign_up`,
  `screen_view`, `password_changed`, `profile_updated`, `sign_out`, `password_reset_requested`)
  або Analytics → **Events** (дані зʼявляються з затримкою до кількох годин).
- **Authentication → Users:** після реєстрації тут з’являється ваш обліковий запис.
- Якщо після `flutterfire configure` застосунок усе ще показує екран «Firebase ще не налаштовано»,
  перевірте, що `lib/firebase_options.dart` не містить `YOUR_API_KEY`.
