import 'package:flutter/material.dart';

/// Показує коротке повідомлення (SnackBar) про результат дії.
void showAppMessage(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(content: Text(message)));
}
