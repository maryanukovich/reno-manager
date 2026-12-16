import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/status_banner.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/avatar_presets.dart';
import '../../models/app_user.dart';
import '../../state/auth_notifier.dart';

/// Редагування профілю: ім’я та фото. Фото обирається з готового набору
/// або задається власним HTTPS-посиланням із попереднім переглядом.
class EditProfileDialog extends StatefulWidget {
  const EditProfileDialog({super.key, required this.user});

  final AppUser user;

  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _urlController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.displayName ?? '');
    _urlController = TextEditingController(text: widget.user.photoUrl ?? '');
    _nameController.addListener(_refresh);
    _urlController.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _nameController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  /// Адреса для попереднього перегляду: лише коректне HTTPS-посилання.
  String? get _previewUrl =>
      Validators.optionalHttpsUrl(_urlController.text) == null &&
              _urlController.text.trim().isNotEmpty
          ? _urlController.text.trim()
          : null;

  Future<void> _save() async {
    final auth = context.read<AuthNotifier>();
    if (auth.isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final url = _urlController.text.trim();
    final ok = await auth.updateProfile(
      displayName: _nameController.text,
      photoUrl: url.isEmpty ? null : url,
    );
    if (!mounted || !ok) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(content: Text('Профіль оновлено.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final loading = auth.isLoading;
    final error = auth.failure?.message;
    final textTheme = Theme.of(context).textTheme;
    final selected = _urlController.text.trim();

    return PopScope(
      canPop: !loading,
      child: AlertDialog(
        backgroundColor: AppColors.surface,
        scrollable: true,
        title: const Text('Редагування профілю'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: 'Ім’я',
                  controller: _nameController,
                  enabled: !loading,
                  textInputAction: TextInputAction.next,
                  validator: Validators.name,
                ),
                const SizedBox(height: 16),
                Text(
                  'Фото профілю',
                  style: textTheme.labelLarge
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final url in avatarPresets)
                      InkWell(
                        borderRadius: BorderRadius.circular(99),
                        onTap: loading ? null : () => _urlController.text = url,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              width: 2,
                              color: selected == url
                                  ? AppColors.accent
                                  : Colors.transparent,
                            ),
                          ),
                          child: UserAvatar(
                            name: widget.user.name,
                            photoUrl: url,
                            radius: 24,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Або власне посилання (HTTPS)',
                  controller: _urlController,
                  hint: 'https://example.com/photo.jpg',
                  keyboardType: TextInputType.url,
                  prefixIcon: Icons.link,
                  enabled: !loading,
                  validator: Validators.optionalHttpsUrl,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    UserAvatar(
                      name: _nameController.text.isEmpty
                          ? widget.user.name
                          : _nameController.text,
                      photoUrl: _previewUrl,
                      radius: 28,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Попередній перегляд. Порожнє поле — без фото.',
                        style: textTheme.bodySmall
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                    TextButton(
                      onPressed:
                          loading ? null : () => _urlController.clear(),
                      child: const Text('Прибрати'),
                    ),
                  ],
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  StatusBanner(message: error, kind: BannerKind.error),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: loading ? null : () => Navigator.of(context).pop(),
            child: const Text('Скасувати'),
          ),
          AppButton(
            label: 'Зберегти',
            expanded: false,
            isLoading: loading,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

