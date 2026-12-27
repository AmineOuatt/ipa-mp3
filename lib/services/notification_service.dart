import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/constants/audio_constants.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  void Function(String action)? _actionCallback;

  NotificationService._internal();

  factory NotificationService() => _instance;

  void setActionCallback(void Function(String action) callback) {
    _actionCallback = callback;
  }

  Future<void> init() async {
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestSoundPermission: false,
          requestBadgePermission: false,
          requestAlertPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: _onNotificationResponse,
    );

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        AudioConstants.notificationChannelId,
        AudioConstants.notificationChannelName,
        importance: Importance.low,
        enableVibration: false,
        playSound: false,
      ),
    );
    try {
      await android?.requestNotificationsPermission();
    } catch (e) {
      debugPrint('Notification permission request skipped/failed: $e');
    }
  }

  /// Shows the audio that is playing, with buttons to control it.
  Future<void> showPlaybackNotification({
    required String title,
    required String subtitle,
  }) {
    AndroidNotificationAction action(
      String id,
      String label, {
      bool closesNotification = false,
    }) => AndroidNotificationAction(
      id,
      label,
      showsUserInterface: true,
      cancelNotification: closesNotification,
    );

    return _show(
      AudioConstants.notificationId,
      title,
      subtitle,
      AndroidNotificationDetails(
        AudioConstants.notificationChannelId,
        AudioConstants.notificationChannelName,
        importance: Importance.low,
        priority: Priority.low,
        playSound: false,
        actions: [
          action(AudioConstants.actionPrevSegment, 'Previous'),
          action(AudioConstants.actionPlayPause, 'Pause'),
          action(AudioConstants.actionNextSegment, 'Next'),
          action(AudioConstants.actionStop, 'Stop', closesNotification: true),
        ],
      ),
    );
  }

  Future<void> cancelNotification() =>
      _plugin.cancel(AudioConstants.notificationId);

  /// Shows [progress] as a bar, from 0 to 100.
  Future<void> showDownloadNotification({
    required String title,
    required String subtitle,
    required int progress,
  }) {
    return _show(
      AudioConstants.downloadNotificationId,
      title,
      subtitle,
      AndroidNotificationDetails(
        AudioConstants.notificationChannelId,
        AudioConstants.notificationChannelName,
        importance: Importance.low,
        priority: Priority.low,
        playSound: false,
        showProgress: true,
        maxProgress: 100,
        progress: progress,
        ongoing: progress < 100,
      ),
    );
  }

  Future<void> cancelDownloadNotification() =>
      _plugin.cancel(AudioConstants.downloadNotificationId);

  Future<void> _show(
    int id,
    String title,
    String subtitle,
    AndroidNotificationDetails android,
  ) {
    return _plugin.show(
      id,
      title,
      subtitle,
      NotificationDetails(
        android: android,
        iOS: DarwinNotificationDetails(
          presentAlert: false,
          presentBadge: false,
          presentSound: false,
          subtitle: subtitle,
        ),
      ),
    );
  }

  void _onNotificationResponse(NotificationResponse response) {
    final actionId = response.actionId;
    if (actionId != null && actionId.isNotEmpty) {
      _actionCallback?.call(actionId);
    }
  }
}
