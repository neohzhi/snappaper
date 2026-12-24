import 'dart:async' show TimeoutException;
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Turns an exception into a short sentence for a snackbar. The full detail
/// goes to the log, not to the person using the app.
///
/// Messages written on purpose for the user (a [StateError] such as "No text
/// was found...") are kept; everything else gets a plain description.
String friendlyError(Object error, [StackTrace? stack]) {
  debugPrint('[error] $error${stack != null ? '\n$stack' : ''}');
  if (error is StateError) return error.message;
  if (error is PlatformException) {
    final m = error.message;
    return (m != null && m.isNotEmpty) ? m : 'a system error occurred';
  }
  if (error is FileSystemException) {
    return 'the file could not be read or written';
  }
  if (error is FormatException) return 'the file is not in a supported format';
  if (error is OutOfMemoryError) return 'the device ran out of memory';
  if (error is TimeoutException) return 'it took too long';
  return 'an unexpected error occurred';
}
