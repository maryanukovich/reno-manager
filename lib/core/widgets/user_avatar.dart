import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Круглий аватар користувача: фото за HTTPS-посиланням або перша літера імені.
/// Якщо зображення не вдалося завантажити, показується літера.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.radius = 44,
  });

  final String name;
  final String? photoUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '?' : trimmed.substring(0, 1).toUpperCase();
    final fallback = Text(
      initial,
      style: TextStyle(
        fontSize: radius * 0.8,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
    final url = photoUrl?.trim() ?? '';
    final size = radius * 2;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surfaceAlt,
        border: Border.all(color: AppColors.border),
      ),
      child: url.isEmpty
          ? fallback
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              // На вебі, якщо сервер зображення не дозволяє завантаження через
              // CORS, використовується звичайний HTML-елемент <img>.
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              errorBuilder: (context, error, stackTrace) => fallback,
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
            ),
    );
  }
}
