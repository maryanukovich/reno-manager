// ПОПЕРЕДЖЕННЯ: це шаблон-заглушка, щоб проєкт компілювався до налаштування Firebase.
// Справжній файл створює FlutterFire CLI. У корені проєкту виконайте:
//
//   dart pub global activate flutterfire_cli
//   flutterfire configure --platforms=web
//
// Команда перезапише цей файл конфігурацією вашого Firebase-проєкту.
// Поки значення містять YOUR_API_KEY, застосунок показує екран з інструкцією.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => web;

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBrLZ9OQN8PvBvY-4jZ_DjrFvUMmmvNerg',
    appId: '1:426410614138:web:35117aed07fcbecea58ac3',
    messagingSenderId: '426410614138',
    projectId: 'reno-mmanager',
    authDomain: 'reno-mmanager.firebaseapp.com',
    storageBucket: 'reno-mmanager.firebasestorage.app',
    measurementId: 'G-KP69PJ2ET1',
  );
}
