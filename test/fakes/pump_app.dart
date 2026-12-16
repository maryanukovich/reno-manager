import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reno_manager/app.dart';
import 'package:reno_manager/core/media/photo_picker.dart';
import 'package:reno_manager/data/renovation_backend.dart';
import 'package:reno_manager/data/settings_repository.dart';
import 'package:reno_manager/data/storage/file_storage_repository.dart';

import 'fakes.dart';

void setScreenSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Запускає застосунок із фейковими сервісами (без Firebase).
Future<void> pumpApp(
  WidgetTester tester,
  FakeAuthRepository auth, {
  RecordingAnalyticsService? analytics,
  String? initialRoute,
  InMemoryRenovationCloud? cloud,
  FileStorageRepository? fileStorage,
  PhotoPicker? photoPicker,
  Size size = const Size(1280, 900),
}) async {
  setScreenSize(tester, size);
  await tester.pumpWidget(
    RenoManagerApp(
      key: UniqueKey(),
      auth: auth,
      analytics: analytics ?? RecordingAnalyticsService(),
      initialRoute: initialRoute,
      backendFactory: (cloud ?? InMemoryRenovationCloud()).backendFor,
      settingsRepository: InMemorySettingsRepository(),
      fileStorage: fileStorage,
      photoPicker: photoPicker,
    ),
  );
  await tester.pumpAndSettle();
}

/// Прокручує до віджета й натискає на нього.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder fieldAt(int index) => find.byType(TextFormField).at(index);
