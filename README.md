# RenoManager

**RenoManager** — планувальник ремонту квартири. Застосунок допомагає організувати ремонтні роботи за приміщеннями, етапами, строками та витратами.

Лабораторні роботи з дисципліни «Кросплатформне програмування»:  
№3 — «Створення базової структури застосунку та основних екранів відповідно до розробленого дизайну»;  
№4 — «Реалізація автентифікації та інтеграція з Firebase»;
№5 — «Робота з локальними даними та керування станом»;  
№6 — «Синхронізація даних із хмарним сховищем. Робота з файлами та медіа»;  
№7 — «Налаштування середовищ та CI/CD для тестування та розгортання застосунку».  
Виконавець: Надорожняк Мар’яна, група ПЗ-35. Національний університет «Львівська політехніка».

> **Статус.** Автентифікація працює через Firebase Authentication (email/пароль). Дані проєктів, приміщень, робіт, витрат, матеріалів і метадані фотографій зберігаються в **Cloud Firestore** окремо для кожного користувача; файли фотографій лежать у **Supabase Storage**. Локально (SharedPreferences) лишаються лише налаштування інтерфейсу: поточний проєкт і способи сортування. Перші дані нового користувача створюються із зразка `lib/data/seed_data.dart`.

## Лабораторна №7: що додано

- **Два середовища (Web):** `config/dev.json` і `config/prod.json` (параметри `APP_ENV`, `APP_NAME`, `ENABLE_LOGGING`) і `--dart-define-from-file`. Відмінності: назва вкладки, стрічка DEV, рядок «Середовище» в профілі, логування (`appLog`), `environment` у Sentry.
- **CI/CD:** `.github/workflows/ci.yml` (GitHub Actions): аналіз і тести на кожен push/PR; збірка Web із потрібною конфігурацією; артефакт збірки; розгортання у Firebase Hosting (`main` → live, `develop` → канал dev).
- `firebase.json` (Hosting + правила Firestore), тест `app_config_test.dart`.

**Налаштування середовищ, GitHub і Hosting: [docs/LAB7_SETUP.md](docs/LAB7_SETUP.md).**

## Лабораторна №6: що додано

- **Cloud Firestore:** колекції `users/{uid}` та підколекції `projects`, `rooms`, `tasks`, `expenses`, `materials`, `photos`; правила доступу в `firestore.rules` (кожен бачить і змінює лише свої дані, перевіряється структура документів).
- **Репозиторії:** `CollectionRepository<T>` (`getAll`, `add`, `update`, `delete` та пакетні `addAll` / `updateAll` / `deleteAll`), реалізація `FirestoreCollectionRepository<T>`, набір `RenovationBackend` для користувача (`FirestoreBackendFactory`), версії в пам’яті для тестів. `RenovationStore` читає й змінює дані лише через них.
- **Хмарне сховище файлів:** `FileStorageRepository` і `SupabaseStorageRepository` (REST API через пакет `http`); bucket і політики доступу в `docs/supabase_storage.sql`.
- **Фотографії приміщень і робіт:** модель `Photo`, вибір файлу (`image_picker`), завантаження в сховище, мініатюри, перегляд, видалення; менеджер стану `PhotoUploadNotifier` (idle → loading → success / failure).
- **Офлайн-режим:** кеш Firestore (`persistenceEnabled`), черга записів без мережі (`lib/data/sync_status.dart`), смуга «Немає зв’язку з хмарою» (`SyncBanner`); конфлікти: остання зміна перемагає, час у полі `updatedAt`.
- **Синхронізація:** кнопка «Синхронізувати з хмарою» в профілі, каскадне видалення (фото разом з файлами), узгодження стану після збою.
- **Тести:** стор на хмарних репозиторіях і фото (`store_test`), репозиторії (`collection_repository_test`), налаштування (`settings_repository_test`), Supabase REST на `MockClient`, менеджер завантаження й галерея в інтерфейсі (`photo_test`).

**Налаштування Firestore та Supabase: [docs/LAB6_SETUP.md](docs/LAB6_SETUP.md).**

## Лабораторна №5: що додано

- **Керування станом (Provider + ChangeNotifier):** `AuthNotifier` (реєстрація, вхід, профіль, пароль) і `RenovationStore` (проєкти, приміщення, роботи, витрати, матеріали, фільтри, сортування). Екрани читають стан через `Consumer`, `context.watch`, `context.select`.
- **Локальне сховище:** SharedPreferences (JSON). У лабораторній №6 дані ремонту перенесено в Cloud Firestore, а `LocalSettingsRepository` зберігає активний проєкт і способи сортування.
- **Екрани перегляду та форми створення/редагування** для проєктів, приміщень, робіт, витрат і матеріалів (`lib/screens/details/`, `lib/screens/forms/`) із валідацією та підтвердженням видалення.
- **Списки:** `CustomScrollView` зі `SliverList` (проєкти, роботи, витрати, матеріали) та `SliverGrid` (приміщення); фільтри за статусом, приміщенням і категорією; сортування; стани «завантаження», «помилка», «порожньо».
- **Тести:** стан (`store_test`), сценарії створення, редагування, видалення та фільтрації в інтерфейсі (`crud_ui_test`).

## Лабораторна №4: що додано

- **Firebase Authentication:** реєстрація, вхід, відновлення пароля листом, вихід, відновлення сеансу після перезавантаження сторінки, редагування профілю (ім’я, фото за HTTPS-посиланням), зміна пароля з повторним підтвердженням особи.
- **Шар сервісів** (`lib/services/`): абстрактний `AuthRepository` і реалізація `FirebaseAuthRepository`; `AnalyticsService`; `ErrorReporter`. Екрани не залежать від Firebase напряму.
- **Firebase Analytics:** події входу, реєстрації та дій профілю; перегляди екранів через `FirebaseAnalyticsObserver`.
- **Звіти про помилки:** Firebase Crashlytics не підтримує Web, тому використано **Sentry** (`sentry_flutter`).
- **Валідація форм** (`Form` + `GlobalKey<FormState>`, `lib/core/utils/validators.dart`) для реєстрації, входу, відновлення, зміни пароля та профілю; стани завантаження, блокування повторної відправки, зрозумілі повідомлення про помилки.
- **Тести:** валідатори та сценарії автентифікації на фейковому репозиторії (без мережі).

**Перед запуском налаштуйте Firebase та Sentry — див. [docs/FIREBASE_SETUP.md](docs/FIREBASE_SETUP.md).** Файл `lib/firebase_options.dart` у репозиторії — шаблон; його перезаписує `flutterfire configure`.

## Технології

- Flutter (Material 3), Dart
- Цільова платформа: Flutter Web (сучасні браузери)
- Firebase: `firebase_core`, `firebase_auth`, `firebase_analytics`, `cloud_firestore`; помилки: `sentry_flutter`; стан: `provider`; налаштування: `shared_preferences`; файли: `http` (Supabase Storage), `image_picker`; `flutter_lints` для аналізу коду

## Реалізовано

- Авторизація, реєстрація, відновлення пароля
- Профіль користувача, зміна пароля
- Головна сторінка: привітання, поточний проєкт, бюджет / витрачено / залишок, прогрес робіт, найближчі завдання, швидкі переходи
- Список проєктів, деталі проєкту, приміщення, ремонтні роботи (з фільтром за статусом), витрати, бюджет, матеріали, фотографії приміщень і робіт
- Адаптивна навігація: бічна панель (ширина ≥ 900 px) або висувне меню (вужче)
- Повторно використовувані віджети в `lib/core/widgets/`

## Структура

```
lib/
  main.dart                 точка входу
  app.dart                  MaterialApp, маршрути
  core/
    theme/app_theme.dart    кольори, відступи, тема
    navigation/             імена маршрутів, навігаційні допоміжні методи
    layout/app_shell.dart   адаптивний каркас із бічною панеллю
    config/app_config.dart  параметри збірки (SENTRY_DSN, SUPABASE_URL, SUPABASE_KEY)
    media/photo_picker.dart вибір фото з пристрою (image_picker)
    utils/formatters.dart   форматування сум і дат
    widgets/                AppButton, AppTextField, AppCard, StatCard,
                            RepairTaskCard, ProjectCard, StatusChip, ...
  models/                   RepairProject, Room, RepairTask, Expense, MaterialItem, Photo, RenovationData, RenovationSettings, AppUser
  state/                    AuthNotifier, RenovationStore, PhotoUploadNotifier, AuthStatusScope
  data/                     collection_repository, renovation_backend, settings_repository, seed_data, avatar_presets
    firestore/              FirestoreCollectionRepository, FirestoreBackendFactory
    storage/                FileStorageRepository, SupabaseStorageRepository
  services/                 auth/ (AuthRepository, FirebaseAuthRepository, AuthFailure),
                            analytics/, monitoring/
  firebase_options.dart     шаблон; створюється командою flutterfire configure
  screens/
    auth/                   login, register, forgot_password
    home/                   home_screen
    profile/                profile_screen, change_password_screen
    projects/               projects, project_details, rooms, tasks, expenses, budget, materials
    details/                room, task, expense, material (перегляд)
    forms/                  project, room, task, expense, material (створення/редагування)
test/                       widget-тести, валідатори, автентифікація, стан, репозиторії, фото (fakes/)
firestore.rules             правила доступу Cloud Firestore
```

## Запуск

Потрібен встановлений [Flutter SDK](https://docs.flutter.dev/get-started/install) із підтримкою Web та Chrome.

Якщо у цій теці ще немає каталогу `web/` (його створює Flutter), виконайте один раз:

```bash
flutter create . --platforms=web --project-name reno_manager
```

Далі (після налаштування Firebase за `docs/FIREBASE_SETUP.md`):

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --dart-define-from-file=config/dev.json --dart-define-from-file=env.json   # dev; для prod: config/prod.json (ключі в env.json, див. env.example.json)
```

Збірка для вебу: `flutter build web`.

## Дані

Користувачі зберігаються у Firebase Authentication. Проєкти, приміщення, роботи, витрати, матеріали та метадані фотографій: у Cloud Firestore (`users/{uid}/…`); файли фотографій: у Supabase Storage (bucket `renomanager-photos`, шлях `uid/…`). Налаштування сортування й поточний проєкт: у SharedPreferences (ключі `reno.<uid>.*`). Кнопка «Скинути дані до початкових» у профілі замінює хмарні дані демонстраційними й видаляє файли фото.
