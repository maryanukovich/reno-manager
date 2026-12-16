import 'dart:async';

import 'package:flutter/foundation.dart';

/// Скільки чекати підтвердження запису від сервера, перш ніж вважати, що запис
/// «у черзі» (немає зв’язку). Сам запис при цьому не скасовується.
const Duration kWriteWait = Duration(seconds: 5);

/// Стан синхронізації з хмарою для інтерфейсу.
///
/// Cloud Firestore з увімкненим офлайн-кешем одразу зберігає зміну на пристрої,
/// а на сервер відправляє, коли з’являється зв’язок. Поки сервер не підтвердив
/// запис, він вважається «очікуючим» ([pending]). Якщо пізніше сервер
/// відхилив зміну (наприклад, правилами), текст помилки потрапляє в [error].
class SyncStatus {
  SyncStatus._();

  /// Кількість змін, які ще не підтверджено сервером.
  static final ValueNotifier<int> pending = ValueNotifier<int>(0);

  /// Остання помилка відкладеної синхронізації (або null).
  static final ValueNotifier<String?> error = ValueNotifier<String?>(null);

  /// Починає відстежувати запис, який ще не підтверджено сервером.
  static void track(Future<void> operation) {
    pending.value += 1;
    operation.then<void>((_) {
      pending.value -= 1;
    }, onError: (Object e) {
      pending.value -= 1;
      error.value = 'Не вдалося синхронізувати зміну: $e';
    });
  }

  static void clearError() => error.value = null;

  /// Скидає стан (для тестів).
  @visibleForTesting
  static void reset() {
    pending.value = 0;
    error.value = null;
  }
}

/// Виконує запис: якщо сервер підтвердив вчасно, повертається звичайно.
/// Якщо ні (немає зв’язку), зміна вважається збереженою в локальному кеші й
/// відправиться пізніше. Помилка, що прийшла вчасно (наприклад,
/// `permission-denied`), передається далі як є.
Future<void> writeOrQueue(
  Future<void> operation, {
  Duration wait = kWriteWait,
}) async {
  try {
    await operation.timeout(wait);
  } on TimeoutException {
    SyncStatus.track(operation);
  }
}
