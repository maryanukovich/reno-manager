import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/photo.dart';
import '../../state/auth_notifier.dart' show OperationStatus;
import '../../state/photo_upload_notifier.dart';
import '../../state/renovation_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_message.dart';
import 'confirm_dialog.dart';

/// Блок «Фотографії» для приміщення ([roomId]) або ремонтної роботи ([taskId]):
/// мініатюри, перегляд у збільшеному вигляді, видалення та додавання нових фото
/// у хмарне сховище.
class PhotoGallery extends StatefulWidget {
  const PhotoGallery({super.key, this.roomId, this.taskId})
      : assert((roomId == null) != (taskId == null));

  final String? roomId;
  final String? taskId;

  @override
  State<PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<PhotoGallery> {
  String? get roomId => widget.roomId;
  String? get taskId => widget.taskId;

  @override
  void initState() {
    super.initState();
    // Результат попередньої операції (наприклад, помилка на іншому екрані)
    // не повинен «просвічувати» в новій галереї.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PhotoUploadNotifier>().reset();
    });
  }

  Future<void> _add(BuildContext context) async {
    final notifier = context.read<PhotoUploadNotifier>();
    await notifier.pickAndUpload(roomId: roomId, taskId: taskId);
    if (!context.mounted) return;
    final message = notifier.message;
    if (message != null) showAppMessage(context, message);
  }

  Future<void> _open(BuildContext context, Photo photo) async {
    final notifier = context.read<PhotoUploadNotifier>();
    final remove = await showDialog<bool>(
      context: context,
      builder: (_) => _PhotoViewer(photo: photo),
    );
    if (remove != true || !context.mounted) return;
    final confirmed = await confirmAction(
      context,
      title: 'Видалити фото?',
      message: 'Файл «${photo.fileName}» буде видалено з хмарного сховища.',
    );
    if (!confirmed || !context.mounted) return;
    await notifier.delete(photo.id);
    if (!context.mounted) return;
    final message = notifier.message;
    if (message != null) showAppMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<RenovationStore>();
    final upload = context.watch<PhotoUploadNotifier>();
    final photos = roomId != null
        ? store.photosOfRoom(roomId!)
        : store.photosOfTask(taskId!);
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);
    final failed = upload.status == OperationStatus.failure;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Фотографії (${photos.length})',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          if (photos.isEmpty)
            Text('Фотографій ще немає.', style: muted)
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final photo in photos)
                  _Thumbnail(photo: photo, onTap: () => _open(context, photo)),
              ],
            ),
          const SizedBox(height: 12),
          AppButton(
            label: 'Додати фото',
            icon: Icons.add_a_photo_outlined,
            variant: AppButtonVariant.outlined,
            expanded: false,
            isLoading: upload.isBusy,
            onPressed: store.storageAvailable ? () => _add(context) : null,
          ),
          if (!store.storageAvailable) ...[
            const SizedBox(height: 8),
            Text(
              'Хмарне сховище не налаштовано: запустіть застосунок із параметрами '
              'SUPABASE_URL і SUPABASE_KEY (див. docs/LAB6_SETUP.md).',
              style: muted,
            ),
          ],
          if (failed && upload.message != null) ...[
            const SizedBox(height: 8),
            Text(
              upload.message!,
              style: muted?.copyWith(color: AppColors.danger),
            ),
          ],
        ],
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.photo, required this.onTap});

  final Photo photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: photo.fileName,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Container(
            width: 96,
            height: 96,
            color: AppColors.surfaceAlt,
            child: _PhotoImage(photo: photo, fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }
}

/// Зображення з індикатором завантаження та заглушкою на випадок помилки.
class _PhotoImage extends StatelessWidget {
  const _PhotoImage({required this.photo, required this.fit});

  final Photo photo;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      photo.url,
      fit: fit,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
      errorBuilder: (context, error, stack) => const Center(
        child: Icon(Icons.broken_image_outlined, color: AppColors.textSecondary),
      ),
    );
  }
}

/// Діалог перегляду фото. Закривається значенням true, якщо натиснуто «Видалити».
class _PhotoViewer extends StatelessWidget {
  const _PhotoViewer({required this.photo});

  final Photo photo;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: AppColors.textSecondary);
    return Dialog(
      backgroundColor: AppColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 640),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: InteractiveViewer(
                  child: _PhotoImage(photo: photo, fit: BoxFit.contain),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                photo.fileName,
                style: Theme.of(context).textTheme.titleSmall,
                overflow: TextOverflow.ellipsis,
              ),
              Text('Завантажено: ${formatDate(photo.uploadedAt)}', style: muted),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('Видалити'),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Закрити'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
