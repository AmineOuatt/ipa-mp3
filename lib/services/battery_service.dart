import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Some Android phones close apps in the background to save battery, even
/// while they play. The user can allow the app to keep running.
class BatteryService {
  static const _channel = MethodChannel('mp360/battery');

  /// Asks Android to leave the app running. Returns false where there is
  /// nothing to ask, such as on iPhone.
  static Future<bool> askToKeepRunning() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      await _channel.invokeMethod<void>('askToKeepRunning');
      return true;
    } catch (e) {
      debugPrint('Could not open the battery settings: $e');
      return false;
    }
  }
}
