import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'file_storage_repository.dart';

/// Хмарне сховище файлів Supabase Storage (REST API через пакет `http`).
///
/// Файли лежать у публічному bucket: посилання на них відкриваються без
/// автентифікації, а завантаження й видалення дозволяються політиками
/// Storage Policies (див. `docs/supabase_storage.sql`).
class SupabaseStorageRepository implements FileStorageRepository {
  SupabaseStorageRepository({
    required String projectUrl,
    required this.apiKey,
    required this.bucket,
    http.Client? client,
  })  : baseUrl = projectUrl.endsWith('/')
            ? projectUrl.substring(0, projectUrl.length - 1)
            : projectUrl,
        _client = client ?? http.Client();

  /// Адреса проєкту, наприклад `https://abcd1234.supabase.co`.
  final String baseUrl;

  /// Публічний ключ (anon / publishable). Секретний `service_role` тут не використовується.
  final String apiKey;
  final String bucket;
  final http.Client _client;

  /// Шлях може містити підпапки, кожен сегмент кодується окремо.
  static String _encodePath(String path) =>
      path.split('/').map(Uri.encodeComponent).join('/');

  Map<String, String> get _authHeaders => {
        'apikey': apiKey,
        // Класичні ключі — це JWT і потребують заголовка Authorization.
        if (apiKey.startsWith('eyJ')) 'Authorization': 'Bearer $apiKey',
      };

  /// Публічне посилання на файл у bucket.
  String publicUrl(String path) =>
      '$baseUrl/storage/v1/object/public/$bucket/${_encodePath(path)}';

  @override
  Future<UploadedFile> upload({
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final uri = Uri.parse('$baseUrl/storage/v1/object/$bucket/${_encodePath(path)}');
    final response = await _client.post(
      uri,
      headers: {..._authHeaders, 'Content-Type': contentType},
      body: bytes,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw StorageException(
        _messageOf(response),
        statusCode: response.statusCode,
      );
    }
    return UploadedFile(path: path, url: publicUrl(path));
  }

  @override
  Future<void> delete(String path) async {
    final uri = Uri.parse('$baseUrl/storage/v1/object/$bucket/${_encodePath(path)}');
    final response = await _client.delete(uri, headers: _authHeaders);
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw StorageException(
        _messageOf(response),
        statusCode: response.statusCode,
      );
    }
  }

  static String _messageOf(http.Response response) {
    final body = response.body;
    return body.isEmpty ? 'HTTP ${response.statusCode}' : body;
  }
}
