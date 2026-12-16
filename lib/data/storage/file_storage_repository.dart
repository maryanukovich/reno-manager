import 'dart:typed_data';

/// Результат завантаження файлу в хмарне сховище.
class UploadedFile {
  const UploadedFile({required this.path, required this.url});

  /// Шлях файлу в bucket (потрібен для видалення).
  final String path;

  /// Публічне посилання на файл.
  final String url;
}

/// Помилка роботи зі сховищем файлів.
class StorageException implements Exception {
  const StorageException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() =>
      'StorageException(${statusCode ?? '-'}): $message';
}

/// Контракт сховища файлів. Реалізація: [SupabaseStorageRepository].
abstract interface class FileStorageRepository {
  /// Завантажує файл за вказаним шляхом і повертає посилання на нього.
  Future<UploadedFile> upload({
    required String path,
    required Uint8List bytes,
    required String contentType,
  });

  /// Видаляє файл за шляхом.
  Future<void> delete(String path);
}

/// Реалізація в пам’яті (тести).
class InMemoryFileStorage implements FileStorageRepository {
  final Map<String, Uint8List> files = {};
  bool failUpload = false;

  @override
  Future<UploadedFile> upload({
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    if (failUpload) throw const StorageException('upload failed', statusCode: 500);
    files[path] = bytes;
    return UploadedFile(path: path, url: 'https://storage.test/$path');
  }

  @override
  Future<void> delete(String path) async {
    files.remove(path);
  }
}
