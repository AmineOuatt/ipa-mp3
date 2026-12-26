import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/utils/duration_formatter.dart';
import 'loop_player.dart';

/// The notification of the downloads, and a plain one for the player that is
/// used only when the media controls could not start.
class NotificationService {
  NotificationService._();

  static final _instance = NotificationService._();

  factory NotificationService() => _instance;

  static const _channelId = 'audio_playback';
  static const _channelName = 'Audio Playback';
  static const _playbackId = 1;
  static const _downloadId = 2001;

  static const _back = 'prev_segment';
  static const _playPause = 'play_pause';
  static const _forward = 'next_segment';
  static const _stop = 'stop';

  final _plugin = FlutterLocalNotificationsPlugin();
  void Function(String action)? _onAction;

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
      onDidReceiveNotificationResponse: (response) {
        final action = response.actionId;
        if (action != null && action.isNotEmpty) _onAction?.call(action);
      },
    );

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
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

  /// Shows what [player] plays, for as long as it plays. [title] gives the name
  /// of the open audio, or null when there is none.
  void followPlayer(LoopPlayer player, {required String? Function() title}) {
    if (defaultTargetPlatform != TargetPlatform.android) return;

    _onAction = (action) {
      switch (action) {
        case _playPause:
          player.isPlaying ? player.pause() : player.play();
        case _back:
          player.skip(const Duration(seconds: -5));
        case _forward:
          player.skip(const Duration(seconds: 5));
        case _stop:
          player.stop();
          _plugin.cancel(_playbackId);
      }
    };

    player.addListener(() {
      final name = title();
      if (!player.isPlaying) {
        _plugin.cancel(_playbackId);
      } else if (name != null) {
        final position = formatDurationWithMs(player.position);
        final duration = formatDurationWithMs(player.duration);
        _showPlayback(name, 'Playing • $position / $duration');
      }
    });
  }

  Future<void> _showPlayback(String title, String subtitle) {
    AndroidNotificationAction action(String id, String label) =>
        AndroidNotificationAction(
          id,
          label,
          showsUserInterface: true,
          cancelNotification: id == _stop,
        );

    return _plugin.show(
      _playbackId,
      title,
      subtitle,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.low,
          priority: Priority.low,
          playSound: false,
          actions: [
            action(_back, 'Previous'),
            action(_playPause, 'Pause'),
            action(_forward, 'Next'),
            action(_stop, 'Stop'),
          ],
        ),
      ),
    );
  }

  /// Shows the [progress] of the downloads, from 0 to 100.
  Future<void> showDownload({
    required String title,
    required String subtitle,
    required int progress,
  }) {
    return _plugin.show(
      _downloadId,
      title,
      subtitle,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.low,
          priority: Priority.low,
          showProgress: true,
          maxProgress: 100,
          progress: progress,
          playSound: false,
          ongoing: progress < 100,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: false,
          presentBadge: false,
          presentSound: false,
          subtitle: subtitle,
        ),
      ),
    );
  }

  Future<void> cancelDownload() => _plugin.cancel(_downloadId);
}
