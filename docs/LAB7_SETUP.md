# Лабораторна робота №7: середовища dev/prod і CI/CD (GitHub Actions + Firebase Hosting)

Цільова платформа: **Web**. Для Web немає Flutter Flavors, тому середовища задаються
файлами конфігурації й параметром `--dart-define-from-file` (варіант 1.2 методички).

## 1. Конфігурації

| Файл | APP_ENV | APP_NAME | ENABLE_LOGGING |
|---|---|---|---|
| `config/dev.json` | development | RenoManager DEV | true |
| `config/prod.json` | production | RenoManager | false |

У файлах лише несекретні параметри. Ключі Supabase та Sentry передаються окремо
(`env.json` локально, GitHub Secrets у CI). Значення читає `lib/core/config/app_config.dart`.

Що відрізняється під час запуску:
- назва вкладки браузера (`RenoManager DEV` / `RenoManager`);
- у dev у кутку є стрічка **DEV**, у prod її немає;
- профіль → «Діагностика»: рядок «Середовище: development/production · логування: …»;
- у prod вимкнено службові повідомлення (`appLog`), Sentry отримує `environment=production`.

## 2. Запуск

```bash
# dev
flutter run -d chrome --dart-define-from-file=config/dev.json --dart-define-from-file=env.json

# prod
flutter run -d chrome --dart-define-from-file=config/prod.json --dart-define-from-file=env.json

# збірка prod
flutter build web --release --dart-define-from-file=config/prod.json --dart-define-from-file=env.json
```

`env.json` (локально, не в git): `SUPABASE_URL`, `SUPABASE_KEY`, `SENTRY_DSN` (див. `env.example.json`).
Прапор `--dart-define-from-file` можна вказати двічі, значення об'єднуються.

## 3. Firebase Hosting

1. Firebase Console → **Build → Hosting → Get started** (кнопка Get started достатня, CLI поки не потрібен).
2. У корені проєкту є `firebase.json` із розділом `hosting` (`public: build/web`, перенаправлення `**` на `/index.html`
   для коректної роботи маршрутів). Якщо у вас уже був `firebase.json` (після `flutterfire configure`), об'єднайте їх:
   збережіть наявні ключі та додайте `hosting` і `firestore`.
3. Локальна перевірка (за бажанням): `npm i -g firebase-tools`, `firebase login`, `flutter build web --release --dart-define-from-file=config/prod.json --dart-define-from-file=env.json`,
   `firebase deploy --only hosting`.

## 4. GitHub і CI/CD

Workflow: `.github/workflows/ci.yml`.

| Подія | Що відбувається |
|---|---|
| push / pull request | `flutter pub get` → `flutter analyze` → `flutter test` |
| push у `develop` | тести → збірка Web із `config/dev.json` → артефакт → прев'ю-канал Hosting `dev` (7 днів) |
| push у `main` | тести → збірка Web із `config/prod.json` → артефакт → розгортання на живий сайт |
| ручний запуск | Actions → CI/CD → Run workflow → вибір dev або prod |

Підготовка:
1. Репозиторій лабораторної №3 має бути на GitHub (Settings → Actions → дозволити workflows). Закомітьте
   `lib/firebase_options.dart` (він містить публічні ідентифікатори вебзастосунку, а не секрети), `config/*.json`,
   `firebase.json`, `.github/`. Файл `env.json` не комітьте.
2. Створіть гілки `main` і `develop`.
3. Секрети: GitHub → репозиторій → Settings → **Secrets and variables → Actions → New repository secret**:

| Secret | Значення |
|---|---|
| `SUPABASE_URL` | Project URL Supabase |
| `SUPABASE_KEY` | публічний ключ Supabase (anon / publishable) |
| `SENTRY_DSN` | DSN Sentry (можна порожній рядок) |
| `FIREBASE_PROJECT_ID` | ID Firebase-проєкту (наприклад, `reno-mmanager`) |
| `FIREBASE_SERVICE_ACCOUNT` | JSON ключа сервісного облікового запису для Hosting |

4. Сервісний обліковий запис. Найпростіше виконати в терміналі в корені проєкту:
   ```bash
   firebase login
   firebase init hosting:github
   ```
   Команда сама створить обліковий запис і секрет у GitHub із назвою на кшталт `FIREBASE_SERVICE_ACCOUNT_RENO_MMANAGER`.
   Або перейменуйте секрет у `ci.yml` (три місця `secrets.FIREBASE_SERVICE_ACCOUNT`), або скопіюйте значення в секрет
   `FIREBASE_SERVICE_ACCOUNT`. На запитання про автоматичне створення workflow відповідайте **No**
   (у нас уже є власний `ci.yml`) і не дозволяйте перезаписати `firebase.json`.
5. Виконайте `git push` у `develop`, потім злийте в `main` (pull request) і дивіться вкладку **Actions**.

## 5. Що перевірити та показати

1. Локально: запуск dev (стрічка DEV, назва вкладки, профіль) і prod (без стрічки).
2. GitHub → Actions: успішний запуск, розгорнуті кроки (checkout, pub get, analyze, test, build, upload artifact, deploy).
3. Підсумок запуску: **Artifacts** (`web-<sha>`), посилання на Hosting у кроці deploy.
4. Відкритий сайт на `https://<project>.web.app` (prod) або прев'ю-канал (dev) із входом і даними.
5. Firebase Console → Hosting: історія розгортань.

## Типові проблеми

| Симптом | Причина |
|---|---|
| Крок `flutter analyze` падає | Є попередження аналізатора; виправте локально (`flutter analyze`) |
| Крок deploy: `Failed to authenticate` | Неправильний `FIREBASE_SERVICE_ACCOUNT` (потрібен весь JSON) або не вказано його секрет |
| На сайті «Firebase ще не налаштовано» | У репозиторії немає справжнього `lib/firebase_options.dart` |
| На сайті «Не вдалося завантажити дані» | У Firebase Authentication → Settings → **Authorized domains** немає домену `*.web.app` / `*.firebaseapp.com` (зазвичай додано автоматично) або не опубліковані правила Firestore |
| Порожня сторінка при переході за прямим URL | Немає перенаправлення на `/index.html` у `firebase.json` |
| Фото не додаються на сайті | У секретах не задано `SUPABASE_URL` / `SUPABASE_KEY` |
