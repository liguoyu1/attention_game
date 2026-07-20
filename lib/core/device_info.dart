import 'dart:io';
import 'package:flutter/foundation.dart';

/// Cross-platform device information.
///
/// Uses [kIsWeb] + [Platform] from `dart:io` — no additional dependencies.
/// Guarded with try/catch so web and unsupported platforms never crash.
class DeviceInfo {
  DeviceInfo._();

  static String get platform {
    if (kIsWeb) return 'web';
    try {
      if (Platform.isAndroid) return 'android';
      if (Platform.isIOS) return 'ios';
    } catch (_) {}
    return 'unknown';
  }

  static String get osVersion {
    try {
      return Platform.operatingSystemVersion;
    } catch (_) {
      return '';
    }
  }

  static String get language {
    try {
      return Platform.localeName;
    } catch (_) {
      return 'en';
    }
  }
}
