import 'package:flutter/foundation.dart';

/// Address given at build time, needed for a physical phone:
/// flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080
const String _customAddress = String.fromEnvironment('API_BASE_URL');

/// Address of the warranty server.
///
/// Inside the Android emulator, "localhost" is the emulator itself and
/// 10.0.2.2 is the computer that runs it.
String get apiBaseUrl {
  if (_customAddress.isNotEmpty) return _customAddress;
  final isAndroidApp =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  return isAndroidApp ? 'http://10.0.2.2:8080' : 'http://localhost:8080';
}
