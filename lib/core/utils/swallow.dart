import 'package:flutter/foundation.dart';

/// Logs a non-fatal error that was intentionally ignored (e.g. best-effort
/// cleanup or fallback paths) so it remains visible in debug logs.
void swallow(String area, Object error, [StackTrace? stack]) {
  assert(() {
    debugPrint('[$area] $error${stack != null ? '\n$stack' : ''}');
    return true;
  }());
}
