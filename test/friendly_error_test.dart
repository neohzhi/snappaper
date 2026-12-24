import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/utils/friendly_error.dart';

void main() {
  test('keeps messages written for people, hides internals', () {
    expect(
      friendlyError(StateError('No text was found.')),
      'No text was found.',
    );
    expect(
      friendlyError(PlatformException(code: 'x', message: 'Disk is full')),
      'Disk is full',
    );
    expect(
      friendlyError(const FileSystemException('open', '/private/path')),
      isNot(contains('/private/path')),
    );
    expect(
      friendlyError(Exception('boom: stack stuff')),
      'an unexpected error occurred',
    );
  });
}
