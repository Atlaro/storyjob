// lib/core/config/storyjob_app_target.dart
import 'package:flutter/foundation.dart' show kIsWeb;

class StoryJobAppTarget {
  static const bool _forceWebWorkspace = bool.fromEnvironment(
    'STORYJOB_WEB_WORKSPACE',
    defaultValue: true,
  );

  static bool get isWebWorkspaceEnabled => kIsWeb && _forceWebWorkspace;
}
