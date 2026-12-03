// lib/data/api_config.dart
import 'package:flutter/foundation.dart';

/// Set at launch with `--dart-define=API_URL=http://<pc-ip>:3000/api`
const _override = String.fromEnvironment('API_URL');

String get apiBase {
  if (_override.isNotEmpty) return _override;
  // Android emulator reaches your PC through 10.0.2.2; Chrome uses localhost.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:3000/api';
  }
  return 'http://localhost:3000/api';
}
