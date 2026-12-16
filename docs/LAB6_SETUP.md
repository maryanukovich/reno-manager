# Налаштування хмарних сервісів для RenoManager (лабораторна робота №6)

Ці кроки виконуються один раз у **вашому** Firebase-проєкті та в **вашому** проєкті
Supabase. За вас їх виконати неможливо: потрібні ваші акаунти.

> Firebase-проєкт, Authentication та `flutterfire configure` уже налаштовані в лабораторній №4
> (див. `FIREBASE_SETUP.md`). Тут додається Firestore та сховище файлів.

## 1. Cloud Firestore

1. Firebase Console → **Build → Firestore Database → Create database**.
2. Оберіть розташування (наприклад, `eur3` або найближчий регіон) → **Next**.
3. Режим безпеки: оберіть **Production mode**. Він забороняє доступ усім; потрібний доступ
   ми відкриваємо власними правилами в кроці 2. (Test mode відкритий для всіх, його варто
   вимикати одразу після тестів.)
4. **Create.**

## 2. Правила доступу Firestore

Варіант А (простий): Firestore Database → вкладка **Rules** → замініть вміст
вмістом файлу `firestore.rules` з кореня проєкту → **Publish**.

Варіант Б (CLI): у файлі `firebase.json` (створений командою `flutterfire configure`)
додайте ключ і виконайте розгортання:

```json
{
  "firestore": { "rules": "firestore.rules" }
}
```

```bash
firebase deploy --only firestore:rules
```

Перевірка: вкладка Rules → **Rules Playground** → `get` для `/databases/(default)/documents/users/UID/projects/p1`
з автентифікацією, uid якої дорівнює `UID` (дозволено), і з іншим uid (заборонено).

## 3. Пакети

```bash
flutter pub get
```

Якщо `pub get` скаржиться на несумісність версій, виконайте:

```bash
flutter pub add cloud_firestore http image_picker
```

(це підбере версії, сумісні з вашим `firebase_core`).

## 4. Supabase Storage (хмарне сховище фотографій)

Firebase Storage вимагає тарифу Blaze (прив’язка банківської картки), тому для лабораторної
використано дозволений методичкою варіант **Supabase Storage** (безкоштовний тариф Free, 1 ГБ).

1. <https://supabase.com> → **New project** (запам’ятайте пароль бази, він тут не потрібен).
2. **SQL Editor → New query** → вставте вміст `docs/supabase_storage.sql` → **Run**.
   Скрипт створює публічний bucket `renomanager-photos` (до 5 МБ, лише JPG/PNG/WebP) і політики доступу.
3. Перевірте: **Storage** → bucket `renomanager-photos` → **Policies** (мають бути політики select / insert / delete).
4. **Project Settings → API** (або **API Keys**): скопіюйте
   - **Project URL**: `https://xxxx.supabase.co`;
   - публічний ключ **anon** (або **publishable**). Секретний ключ `service_role` не використовуйте.

## 5. Запуск із ключами

Створіть файл `env.json` у корені проєкту (за зразком `env.example.json`; він у `.gitignore`):

```json
{
  "SUPABASE_URL": "https://xxxx.supabase.co",
  "SUPABASE_KEY": "ваш публічний ключ",
  "SENTRY_DSN": ""
}
```

```bash
flutter run -d chrome --dart-define-from-file=env.json
```

Без `SUPABASE_URL` і `SUPABASE_KEY` застосунок працює, але кнопка «Додати фото» вимкнена й
показує підказку. Без `SENTRY_DSN` Sentry вимкнено.

## 6. Що перевірити

1. Вхід в обліковий запис → **Firebase Console → Firestore Database → Data**: з’явилась
   колекція `users` → документ вашого `uid` → підколекції `projects`, `rooms`, `tasks`, `expenses`, `materials`.
2. Створіть/відредагуйте/видаліть приміщення, роботу, витрату, матеріал: зміни одразу видно у Firestore.
3. Відкрийте приміщення → **Додати фото** → оберіть зображення: у Supabase → Storage → bucket
   з’явиться файл `uid/…`, а у Firestore: `users/uid/photos/…` з полями `fileName`, `url`, `storagePath`, `uploadedAt`, `roomId`.
4. Відкрийте фото → **Видалити**: зникають і файл, і документ.
5. Профіль → **Синхронізувати з хмарою** перечитує дані з Firestore.
6. Увійдіть з іншого браузера в той самий обліковий запис: дані ті самі.

## 7. Офлайн-режим і конфлікти

Застосунок працює без мережі: Cloud Firestore зберігає дані й невідправлені зміни в кеші браузера
(`persistenceEnabled`, див. `main.dart`).

Як перевірити:
1. Відкрийте застосунок, дочекайтеся даних. F12 → вкладка **Network** → у списку «No throttling» оберіть **Offline**.
2. Додайте або змініть витрату чи роботу: зміна одразу видна в застосунку, а вгорі з'являється смуга
   «Немає зв'язку з хмарою: зміни (N) збережено на пристрої…».
3. Поверніть **No throttling**: смуга зникає, а в Firestore Data з'являється зміна.
4. Файли (фото) без мережі додати неможливо: це повідомить помилка, оскільки завантаження йде в Supabase.

Конфлікти: якщо ту саму сутність змінили з двох пристроїв, діє правило «остання зміна перемагає» на рівні
документа; час останньої зміни зберігається в службовому полі `updatedAt`. Кнопка «Синхронізувати з хмарою»
в профілі підтягує зміни з іншого пристрою. Обмеження: у режимі інкогніто та у кількох вкладках одночасно
кеш Firestore у вебі може бути недоступним.

## Типові проблеми

| Симптом | Причина й рішення |
|---|---|
| Екран «Не вдалося завантажити дані з хмари» | Не створено базу Firestore (крок 1), не опубліковано правила (крок 2) або немає мережі. Перевірте консоль браузера (F12) |
| `permission-denied` у консолі | Правила Firestore не опубліковані або uid користувача не збігається. Перепублікуйте `firestore.rules` |
| `Cloud Firestore API has not been used…` | Перейдіть за посиланням з повідомлення та ввімкніть API |
| «Додати фото» неактивна | Не передано `SUPABASE_URL` / `SUPABASE_KEY` під час запуску |
| Помилка 403 / `row-level security` під час завантаження | Не виконано `docs/supabase_storage.sql` або bucket має іншу назву (змінна `SUPABASE_BUCKET`) |
| Мініатюра показує «зламану картинку» | Bucket не публічний або URL проєкту введено неправильно |
