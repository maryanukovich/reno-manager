import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:reno_manager/data/collection_repository.dart';
import 'package:reno_manager/data/renovation_backend.dart';
import 'package:reno_manager/data/seed_data.dart';
import 'package:reno_manager/models/photo.dart';
import 'package:reno_manager/models/renovation_data.dart';
import 'package:reno_manager/models/room.dart';

Room _room(String id, String name) => Room(
      id: id,
      projectId: 'p1',
      name: name,
      type: 'Кухня',
      area: 10,
      description: '',
    );

void main() {
  group('CollectionRepository (в пам’яті)', () {
    late InMemoryCollectionRepository<Room> repo;
    setUp(() => repo = InMemoryCollectionRepository<Room>(idOf: (e) => e.id));

    test('add, getAll, update, delete', () async {
      await repo.add(_room('r1', 'Кухня'));
      await repo.add(_room('r2', 'Спальня'));
      expect((await repo.getAll()).length, 2);

      await repo.update(_room('r1', 'Нова кухня'));
      final rooms = await repo.getAll();
      expect(rooms.firstWhere((r) => r.id == 'r1').name, 'Нова кухня');

      await repo.delete('r2');
      expect((await repo.getAll()).map((r) => r.id), ['r1']);
    });

    test('update неіснуючого документа завершується помилкою', () async {
      await expectLater(repo.update(_room('nope', 'X')), throwsStateError);
    });

    test('пакетні операції', () async {
      await repo.addAll([_room('a', 'A'), _room('b', 'B'), _room('c', 'C')]);
      await repo.updateAll([_room('a', 'A2'), _room('b', 'B2')]);
      await repo.deleteAll(['c']);
      final names = (await repo.getAll()).map((r) => r.name).toSet();
      expect(names, {'A2', 'B2'});
    });
  });

  group('RenovationBackend', () {
    test('writeAll + loadAll повертають ті самі дані', () async {
      final backend = InMemoryRenovationCloud().backendFor('u1');
      final seed = SeedData.create();
      await backend.writeAll(seed);
      final loaded = await backend.loadAll();
      expect(loaded.projects.length, seed.projects.length);
      expect(loaded.tasks.length, seed.tasks.length);
      expect(loaded.expenses.length, seed.expenses.length);
    });

    test('clearAll видаляє всі документи', () async {
      final backend = InMemoryRenovationCloud().backendFor('u1');
      await backend.writeAll(SeedData.create());
      await backend.clearAll();
      final loaded = await backend.loadAll();
      expect(loaded.projects, isEmpty);
      expect(loaded.rooms, isEmpty);
      expect(loaded.photos, isEmpty);
    });

    test('дані різних користувачів ізольовані', () async {
      final cloud = InMemoryRenovationCloud();
      await cloud.backendFor('u1').writeAll(SeedData.create());
      expect((await cloud.backendFor('u2').loadAll()).projects, isEmpty);
    });

    test('позначка «початкові дані створено» зберігається', () async {
      final backend = InMemoryRenovationCloud().backendFor('u1');
      expect(await backend.user.isSeeded(), isFalse);
      await backend.user.markSeeded();
      expect(await backend.user.isSeeded(), isTrue);
    });
  });

  group('Серіалізація', () {
    test('RenovationData.toJson/fromJson без втрат, включно з фото', () {
      final seed = SeedData.create().copyWith(photos: [
        Photo(
          id: 'ph1',
          projectId: 'p1',
          roomId: 'r1',
          fileName: 'kitchen.jpg',
          url: 'https://example.com/kitchen.jpg',
          storagePath: 'u1/ph1-kitchen.jpg',
          uploadedAt: DateTime.utc(2026, 11, 20, 10, 30),
        ),
      ]);
      final restored = RenovationData.fromJson(
        jsonDecode(jsonEncode(seed.toJson())) as Map<String, dynamic>,
      );
      expect(jsonEncode(restored.toJson()), jsonEncode(seed.toJson()));
      expect(restored.photos.single.roomId, 'r1');
      expect(restored.photos.single.taskId, isNull);
    });
  });
}
