/// Фотографія приміщення або ремонтної роботи.
///
/// Сам файл лежить у хмарному сховищі (Supabase Storage), а в Cloud Firestore
/// зберігаються метадані: назва файлу, посилання, дата завантаження та зв’язок
/// з приміщенням ([roomId]) або ремонтною роботою ([taskId]).
class Photo {
  const Photo({
    required this.id,
    required this.projectId,
    this.roomId,
    this.taskId,
    required this.fileName,
    required this.url,
    required this.storagePath,
    required this.uploadedAt,
  }) : assert(
          (roomId == null) != (taskId == null),
          'Фото має бути пов’язане з приміщенням або з роботою (одним із двох)',
        );

  final String id;
  final String projectId;

  /// Приміщення, до якого належить фото (або null, якщо фото роботи).
  final String? roomId;

  /// Ремонтна робота, до якої належить фото (або null, якщо фото приміщення).
  final String? taskId;

  /// Початкова назва файлу (для показу користувачеві).
  final String fileName;

  /// Публічне посилання на файл у хмарному сховищі.
  final String url;

  /// Шлях файлу в bucket (потрібен для видалення).
  final String storagePath;
  final DateTime uploadedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'projectId': projectId,
        'roomId': roomId,
        'taskId': taskId,
        'fileName': fileName,
        'url': url,
        'storagePath': storagePath,
        'uploadedAt': uploadedAt.toIso8601String(),
      };

  factory Photo.fromJson(Map<String, dynamic> json) => Photo(
        id: json['id'] as String,
        projectId: json['projectId'] as String,
        roomId: json['roomId'] as String?,
        taskId: json['taskId'] as String?,
        fileName: json['fileName'] as String,
        url: json['url'] as String,
        storagePath: json['storagePath'] as String,
        uploadedAt: DateTime.parse(json['uploadedAt'] as String),
      );
}
