import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Version and build number from the platform (`pubspec.yaml`'s `1.0.0+1` ->
/// version 1.0.0, build number 1). Read once.
final packageInfoProvider = FutureProvider<PackageInfo>(
  (ref) => PackageInfo.fromPlatform(),
);
