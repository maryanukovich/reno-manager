import 'package:flutter/foundation.dart';

import '../core/media/photo_picker.dart';
import '../data/storage/file_storage_repository.dart';
import 'auth_notifier.dart' show OperationStatus;
import 'renovation_store.dart';
import '../core/config/app_logger.dart';

/// Менеджер стану додавання та видалення фотографій.
///
/// Веде операцію через стани idle → loading → success / failure, щоб екран міг
/// показати індикатор, блокувати повторні натискання та вивести помилку.
/// Самі дані (метадані й файли) змінює [RenovationStore].
class PhotoUploadNotifier extends ChangeNotifier {
  PhotoUploadNotifier({
    required RenovationStore store,
    required PhotoPicker picker,
  })  : _store = store,
        _picker = picker;

  final RenovationStore _store;
  final PhotoPicker _picker;

  OperationStatus _status = OperationStatus.idle;
  String? _message;
  bool _disposed = false;

  OperationStatus get status => _status;
  bool get isBusy => _status == OperationStatus.loading;

  /// Повідомлення про результат останньої операції (успіх або помилка).
  String? get message => _message;

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Скидає результат попередньої операції.
  void reset() {
    if (_status == OperationStatus.idle && _message == null) return;
    _status = OperationStatus.idle;
    _message = null;
    notifyListeners();
  }

  /// Дозволяє вибрати файл, завантажує його й зберігає запис про фото.
  /// Повертає true, якщо фото додано. Скасований вибір не вважається помилкою.
  Future<bool> pickAndUpload({String? roomId, String? taskId}) async {
    if (isBusy) return false;
    _status = OperationStatus.loading;
    _message = null;
    notifyListeners();
    try {
      final picked = await _picker.pickFromGallery();
      if (picked == null) {
        _status = OperationStatus.idle;
        notifyListeners();
        return false;
      }
      await _store.addPhoto(file: picked, roomId: roomId, taskId: taskId);
      _status = OperationStatus.success;
      _message = 'Фотографію додано.';
      notifyListeners();
      return true;
    } on PhotoException catch (error) {
      return _fail(error.message);
    } on StorageException catch (error) {
      appLog('PhotoUploadNotifier upload error: $error');
      return _fail('Не вдалося завантажити файл у хмарне сховище.');
    } catch (error) {
      appLog('PhotoUploadNotifier error: $error');
      return _fail('Не вдалося зберегти фото. Перевірте з’єднання й спробуйте ще раз.');
    }
  }

  /// Видаляє фотографію (запис і файл). Повертає true у разі успіху.
  Future<bool> delete(String photoId) async {
    if (isBusy) return false;
    _status = OperationStatus.loading;
    _message = null;
    notifyListeners();
    try {
      await _store.deletePhoto(photoId);
      _status = OperationStatus.success;
      _message = 'Фотографію видалено.';
      notifyListeners();
      return true;
    } catch (error) {
      appLog('PhotoUploadNotifier delete error: $error');
      return _fail('Не вдалося видалити фото.');
    }
  }

  bool _fail(String message) {
    _status = OperationStatus.failure;
    _message = message;
    notifyListeners();
    return false;
  }
}
