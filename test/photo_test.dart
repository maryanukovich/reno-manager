import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:reno_manager/core/media/photo_picker.dart';
import 'package:reno_manager/core/navigation/app_routes.dart';
import 'package:reno_manager/core/widgets/app_button.dart';
import 'package:reno_manager/data/renovation_backend.dart';
import 'package:reno_manager/data/settings_repository.dart';
import 'package:reno_manager/data/storage/file_storage_repository.dart';
import 'package:reno_manager/data/storage/supabase_storage_repository.dart';
import 'package:reno_manager/state/auth_notifier.dart' show OperationStatus;
import 'package:reno_manager/state/photo_upload_notifier.dart';
import 'package:reno_manager/state/renovation_store.dart';

import 'fakes/fakes.dart';
import 'fakes/pump_app.dart';

class FakePhotoPicker implements PhotoPicker {
  PickedPhoto? next = PickedPhoto(
    name: 'living-room.jpg',
    bytes: Uint8List.fromList(List.filled(32, 1)),
    contentType: 'image/jpeg',
  );

  @override
  Future<PickedPhoto?> pickFromGallery() async => next;
}

RenovationStore storeOf(WidgetTester tester) =>
    Provider.of<RenovationStore>(
      tester.element(find.byType(Scaffold).first),
      listen: false,
    );

void main() {
  group('SupabaseStorageRepository (REST через http)', () {
    SupabaseStorageRepository build(
      MockClient client, {
      String key = 'sb_publishable_test',
    }) =>
        SupabaseStorageRepository(
          projectUrl: 'https://abc.supabase.co/',
          apiKey: key,
          bucket: 'photos',
          client: client,
        );

    test('завантаження: POST у потрібний bucket і публічне посилання', () async {
      late http.Request seen;
      final repo = build(MockClient((request) async {
        seen = request;
        return http.Response('{"Key":"photos/u1/a b.jpg"}', 200);
      }));

      final result = await repo.upload(
        path: 'u1/a b.jpg',
        bytes: Uint8List.fromList([1, 2, 3]),
        contentType: 'image/jpeg',
      );

      expect(seen.method, 'POST');
      expect(seen.url.toString(),
          'https://abc.supabase.co/storage/v1/object/photos/u1/a%20b.jpg');
      expect(seen.headers['apikey'], 'sb_publishable_test');
      expect(seen.headers['Content-Type'], startsWith('image/jpeg'));
      expect(seen.bodyBytes, [1, 2, 3]);
      expect(result.path, 'u1/a b.jpg');
      expect(result.url,
          'https://abc.supabase.co/storage/v1/object/public/photos/u1/a%20b.jpg');
    });

    test('класичний JWT-ключ додається ще й у заголовок Authorization',
        () async {
      late http.Request seen;
      final repo = build(
        MockClient((request) async {
          seen = request;
          return http.Response('{}', 200);
        }),
        key: 'eyJhbGciOi.test.key',
      );
      await repo.upload(
        path: 'u1/a.png',
        bytes: Uint8List(1),
        contentType: 'image/png',
      );
      expect(seen.headers['Authorization'], 'Bearer eyJhbGciOi.test.key');
    });

    test('новий publishable-ключ не потрапляє в Authorization', () async {
      late http.Request seen;
      final repo = build(MockClient((request) async {
        seen = request;
        return http.Response('{}', 200);
      }));
      await repo.upload(
        path: 'u1/a.png',
        bytes: Uint8List(1),
        contentType: 'image/png',
      );
      expect(seen.headers.containsKey('Authorization'), isFalse);
    });

    test('помилка сервера перетворюється на StorageException', () async {
      final repo = build(MockClient(
        (request) async => http.Response('{"message":"policy"}', 403),
      ));
      await expectLater(
        repo.upload(path: 'u1/a.png', bytes: Uint8List(1), contentType: 'image/png'),
        throwsA(
          isA<StorageException>().having((e) => e.statusCode, 'statusCode', 403),
        ),
      );
    });

    test('видалення: DELETE за шляхом файлу', () async {
      late http.Request seen;
      final repo = build(MockClient((request) async {
        seen = request;
        return http.Response('{}', 200);
      }));
      await repo.delete('u1/a.png');
      expect(seen.method, 'DELETE');
      expect(seen.url.path, '/storage/v1/object/photos/u1/a.png');
    });
  });

  group('PhotoUploadNotifier', () {
    late InMemoryFileStorage storage;
    late RenovationStore store;
    late FakePhotoPicker picker;
    late PhotoUploadNotifier notifier;

    setUp(() async {
      storage = InMemoryFileStorage();
      store = RenovationStore(
        backendFactory: InMemoryRenovationCloud().backendFor,
        settingsRepository: InMemorySettingsRepository(),
        storage: storage,
      );
      await store.bindUser('u1');
      picker = FakePhotoPicker();
      notifier = PhotoUploadNotifier(store: store, picker: picker);
    });

    tearDown(() {
      notifier.dispose();
      store.dispose();
    });

    test('успішне додавання: стани loading → success', () async {
      final states = <OperationStatus>[];
      notifier.addListener(() => states.add(notifier.status));

      final ok = await notifier.pickAndUpload(roomId: store.rooms.first.id);

      expect(ok, isTrue);
      expect(states.first, OperationStatus.loading);
      expect(notifier.status, OperationStatus.success);
      expect(notifier.message, 'Фотографію додано.');
      expect(store.photos, hasLength(1));
    });

    test('скасований вибір не вважається помилкою', () async {
      picker.next = null;
      final ok = await notifier.pickAndUpload(roomId: store.rooms.first.id);
      expect(ok, isFalse);
      expect(notifier.status, OperationStatus.idle);
      expect(store.photos, isEmpty);
    });

    test('непідтримуваний формат: повідомлення для користувача', () async {
      picker.next = PickedPhoto(
        name: 'doc.pdf',
        bytes: Uint8List(4),
        contentType: 'application/pdf',
      );
      final ok = await notifier.pickAndUpload(roomId: store.rooms.first.id);
      expect(ok, isFalse);
      expect(notifier.status, OperationStatus.failure);
      expect(notifier.message, contains('JPG'));
    });

    test('збій сховища: status failure і фото не додається', () async {
      storage.failUpload = true;
      final ok = await notifier.pickAndUpload(roomId: store.rooms.first.id);
      expect(ok, isFalse);
      expect(notifier.status, OperationStatus.failure);
      expect(store.photos, isEmpty);
    });

    test('видалення фото', () async {
      await notifier.pickAndUpload(roomId: store.rooms.first.id);
      final id = store.photos.single.id;
      expect(await notifier.delete(id), isTrue);
      expect(store.photos, isEmpty);
      expect(notifier.message, 'Фотографію видалено.');
    });

    test('reset очищує результат', () async {
      storage.failUpload = true;
      await notifier.pickAndUpload(roomId: store.rooms.first.id);
      notifier.reset();
      expect(notifier.status, OperationStatus.idle);
      expect(notifier.message, isNull);
    });
  });

  group('Галерея фотографій на екрані приміщення', () {
    FakeAuthRepository signedIn() =>
        FakeAuthRepository(signedIn: FakeAuthRepository.mariana);

    Future<void> openLivingRoom(WidgetTester tester) async {
      await tapVisible(tester, find.text('Вітальня').first);
    }

    testWidgets('без налаштованого сховища кнопка вимкнена і є підказка',
        (tester) async {
      await pumpApp(tester, signedIn(), initialRoute: AppRoutes.rooms);
      await openLivingRoom(tester);

      expect(find.text('Фотографії (0)'), findsOneWidget);
      expect(find.textContaining('Хмарне сховище не налаштовано'), findsOneWidget);
      final button = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Додати фото'),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('додавання фото через кнопку', (tester) async {
      final picker = FakePhotoPicker();
      await pumpApp(
        tester,
        signedIn(),
        initialRoute: AppRoutes.rooms,
        fileStorage: InMemoryFileStorage(),
        photoPicker: picker,
      );
      await openLivingRoom(tester);
      expect(find.text('Фотографії (0)'), findsOneWidget);

      await tapVisible(tester, find.widgetWithText(AppButton, 'Додати фото'));

      expect(find.text('Фотографії (1)'), findsOneWidget);
      expect(find.text('Фотографію додано.'), findsOneWidget);
      expect(storeOf(tester).photos.single.fileName, 'living-room.jpg');
    });

    testWidgets('перегляд і видалення фото з підтвердженням', (tester) async {
      await pumpApp(
        tester,
        signedIn(),
        initialRoute: AppRoutes.rooms,
        fileStorage: InMemoryFileStorage(),
        photoPicker: FakePhotoPicker(),
      );
      await openLivingRoom(tester);
      await tapVisible(tester, find.widgetWithText(AppButton, 'Додати фото'));

      await tapVisible(tester, find.byTooltip('living-room.jpg'));
      expect(find.text('living-room.jpg'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Видалити'));

      expect(find.text('Видалити фото?'), findsOneWidget);
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Видалити'),
        ),
      );

      expect(storeOf(tester).photos, isEmpty);
      expect(find.text('Фотографії (0)'), findsOneWidget);
    });
  });
}
