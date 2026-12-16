import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Обраний користувачем файл зображення.
class PickedPhoto {
  const PickedPhoto({
    required this.name,
    required this.bytes,
    required this.contentType,
  });

  final String name;
  final Uint8List bytes;
  final String contentType;
}

/// Вибір фотографії з пристрою. Інтерфейс дозволяє підмінити плагін у тестах.
abstract interface class PhotoPicker {
  /// Повертає обране зображення або null, якщо вибір скасовано.
  Future<PickedPhoto?> pickFromGallery();
}

/// Реалізація на основі плагіна `image_picker`.
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<PickedPhoto?> pickFromGallery() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1920,
      imageQuality: 85,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return PickedPhoto(
      name: file.name,
      bytes: bytes,
      contentType: contentTypeOf(file.name, file.mimeType),
    );
  }

  /// Тип вмісту: з відомостей плагіна або за розширенням файлу.
  static String contentTypeOf(String fileName, String? mimeType) {
    if (mimeType != null && mimeType.startsWith('image/')) return mimeType;
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}
