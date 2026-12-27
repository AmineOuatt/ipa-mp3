import 'package:flutter/foundation.dart';

/// Whether the app runs on Android or iOS, the only systems where it plays in
/// the background and shows notifications.
bool get isPhone =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);
