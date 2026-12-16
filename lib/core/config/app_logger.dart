import 'package:flutter/foundation.dart';

import 'app_config.dart';

/// Діагностичні повідомлення. У середовищі prod (ENABLE_LOGGING=false)
/// нічого не виводиться, у dev повідомлення йдуть у консоль.
void appLog(String message) {
  if (AppConfig.enableLogging) debugPrint(message);
}
