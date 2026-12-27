import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../core/utils/audio_path.dart';
import 'widget_service.dart';

class AppAudioHandler extends BaseAudioHandler with SeekHandler {
  static const _skip = Duration(seconds: 5);
  static const _back = MediaControl(
    androidIcon: 'drawable/ic_replay_5',
    label: 'Back 5 seconds',
    action: MediaAction.rewind,
  );
  static const _forward = MediaControl(
    androidIcon: 'drawable/ic_forward_5',
    label: 'Forward 5 seconds',
    action: MediaAction.fastForward,
  );

  final AudioPlayer _player;

  String? _mediaId;
  String? _mediaTitle;
  String? _mediaArtist;

  VoidCallback? onSkipToNext;
  VoidCallback? onSkipToPrevious;
  VoidCallback? onStopRequested;

  AppAudioHandler(this._player) {
    _player.playerStateStream.listen(_broadcastPlaybackState);
    _player.playbackEventStream.listen((event) {
      _broadcastPlaybackState(_player.playerState);
    });
    _player.durationStream.listen((Duration? duration) {
      if (_mediaId != null) {
        _publishMediaItem(duration: duration);
      }
    });

    _initAudioSession();
  }

  void _initAudioSession() {
    AudioSession.instance
        .then((session) async {
          await session.configure(const AudioSessionConfiguration.music());
          session.becomingNoisyEventStream.listen((_) {
            _player.pause();
          });
          session.interruptionEventStream.listen((event) {
            if (event.begin) {
              switch (event.type) {
                case AudioInterruptionType.duck:
                  _player.setVolume(0.5);
                  break;
                case AudioInterruptionType.pause:
                case AudioInterruptionType.unknown:
                  _player.pause();
                  break;
              }
            } else {
              switch (event.type) {
                case AudioInterruptionType.duck:
                  _player.setVolume(1.0);
                  break;
                case AudioInterruptionType.pause:
                  _player.play();
                  break;
                case AudioInterruptionType.unknown:
                  break;
              }
            }
          });
        })
        .catchError((e) {
          debugPrint('AudioSession error: $e');
        });
  }

  Future<void> publishNowPlaying({
    required String id,
    required String title,
    String? artist,
    Duration? duration,
  }) async {
    _mediaId = id;
    _mediaTitle = title;
    _mediaArtist = artist;
    _publishMediaItem(duration: duration ?? _player.duration);
  }

  void _publishMediaItem({Duration? duration}) {
    final id = _mediaId;
    final title = _mediaTitle;
    if (id == null || title == null) return;

    mediaItem.add(
      MediaItem(id: id, title: title, artist: _mediaArtist, duration: duration),
    );

    WidgetService.updateWidget(
      title: title,
      artist: _mediaArtist ?? 'MP360',
      isPlaying: _player.playing,
    );
  }

  void _broadcastPlaybackState(PlayerState state) {
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          _back,
          state.playing ? MediaControl.pause : MediaControl.play,
          _forward,
          MediaControl.skipToNext,
          MediaControl.stop,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.setSpeed,
        },
        // The small notification only has room for three buttons.
        androidCompactActionIndices: const [1, 2, 3],
        processingState: _mapProcessingState(state.processingState),
        playing: state.playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
      ),
    );

    WidgetService.updateWidget(
      title: _mediaTitle ?? 'MP360',
      artist: _mediaArtist ?? 'No Audio Playing',
      isPlaying: state.playing,
    );
  }

  AudioProcessingState _mapProcessingState(ProcessingState state) =>
      switch (state) {
        ProcessingState.idle => AudioProcessingState.idle,
        ProcessingState.loading => AudioProcessingState.loading,
        ProcessingState.buffering => AudioProcessingState.buffering,
        ProcessingState.ready => AudioProcessingState.ready,
        ProcessingState.completed => AudioProcessingState.completed,
      };

  @override
  Future<void> play() async {
    final id = _mediaId ?? '';
    final needsSource =
        _player.processingState == ProcessingState.idle ||
        _player.processingState == ProcessingState.completed;
    if (needsSource && id.isNotEmpty) {
      try {
        await _player.setAudioSource(
          AudioSource.uri(audioUri(id)),
          initialPosition: _player.position,
        );
      } catch (e) {
        debugPrint('Error recovering in handler.play: $e');
      }
    }
    return _player.play();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    onStopRequested?.call();
    await _player.stop();
    await _player.seek(Duration.zero);
    playbackState.add(
      playbackState.value.copyWith(
        processingState: AudioProcessingState.idle,
        playing: false,
      ),
    );
    await WidgetService.clearWidget();
    return super.stop();
  }

  /// The app was removed from the recent apps of Android.
  @override
  Future<void> onTaskRemoved() => stop();

  @override
  Future<void> seek(Duration position) async {
    await _player.seek(position);
    playbackState.add(playbackState.value.copyWith(updatePosition: position));
  }

  @override
  Future<void> skipToNext() async => onSkipToNext?.call();

  @override
  Future<void> skipToPrevious() async => onSkipToPrevious?.call();

  @override
  Future<void> fastForward() {
    final target = _player.position + _skip;
    final duration = _player.duration ?? Duration.zero;
    return seek(target < duration ? target : duration);
  }

  @override
  Future<void> rewind() {
    final target = _player.position - _skip;
    return seek(target > Duration.zero ? target : Duration.zero);
  }
}

AppAudioHandler? appAudioHandler;
AudioPlayer? _appPlayer;
AudioPlayer get appPlayer => _appPlayer ??= AudioPlayer();
set appPlayer(AudioPlayer player) => _appPlayer = player;

Future<void> publishNowPlayingMetadata({
  required String id,
  required String title,
  String? artist,
  Duration? duration,
}) async {
  await appAudioHandler?.publishNowPlaying(
    id: id,
    title: title,
    artist: artist,
    duration: duration,
  );
}
