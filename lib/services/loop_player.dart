import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../core/utils/audio_path.dart';

/// Plays an audio, and repeats the part between [loopStart] and [loopEnd].
///
/// The surahs that the user only listens to go through the same [AudioPlayer].
/// They are not the open audio, so they change nothing here.
class LoopPlayer extends ChangeNotifier {
  LoopPlayer(this._player)
    : _address = addressOf(_player),
      _isPlaying = _player.playing,
      _position = _player.position,
      _duration = _player.duration ?? Duration.zero {
    _subscriptions = [
      _player.positionStream.listen(
        _onPosition,
        onError: (Object e) => debugPrint('Position stream error: $e'),
      ),
      _player.durationStream.listen(
        _onDuration,
        onError: (Object e) => debugPrint('Duration stream error: $e'),
      ),
      _player.playerStateStream.listen(
        _onState,
        onError: (Object e) => debugPrint('Player state stream error: $e'),
      ),
    ];
  }

  final AudioPlayer _player;

  /// The address of the open audio.
  Uri? _address;

  late final List<StreamSubscription<void>> _subscriptions;

  bool _isPlaying;
  bool _isLooping = true;
  Duration _position;
  Duration _duration;
  Duration _loopStart = Duration.zero;
  Duration _loopEnd = Duration.zero;

  bool get isPlaying => _isPlaying;
  bool get isLooping => _isLooping;
  Duration get position => _position;
  Duration get duration => _duration;
  Duration get loopStart => _loopStart;
  Duration get loopEnd => _loopEnd;

  /// Whether an audio is open and can be played as it is.
  bool get isReady =>
      _isInPlayer && _player.processingState != ProcessingState.idle;

  bool get _isInPlayer => _address != null && addressOf(_player) == _address;

  /// Where [time] is in the audio, from 0 to 1. [ifEmpty] is used when no audio
  /// is open.
  double fractionOf(Duration time, {double ifEmpty = 0}) =>
      _duration.inMilliseconds > 0
      ? time.inMilliseconds / _duration.inMilliseconds
      : ifEmpty;

  /// The time at [fraction] of the audio.
  Duration timeAt(double fraction) =>
      Duration(milliseconds: (_duration.inMilliseconds * fraction).toInt());

  void _onPosition(Duration position) {
    if (!_isInPlayer) return;
    _position = position;
    notifyListeners();
    if (_isLooping && _loopEnd > Duration.zero && position >= _loopEnd) {
      _player.seek(_loopStart);
    }
  }

  void _onDuration(Duration? duration) {
    if (!_isInPlayer) return;
    _duration = duration ?? Duration.zero;
    if (_loopEnd == Duration.zero || _loopEnd > _duration) {
      _loopEnd = _duration;
    }
    notifyListeners();
  }

  void _onState(PlayerState state) {
    _isPlaying = state.playing && _isInPlayer;
    notifyListeners();
    if (!_isInPlayer) return;
    if (state.processingState == ProcessingState.completed) {
      if (_isLooping) {
        _player.seek(_loopStart);
        // Not awaited: it returns only when playback stops.
        _player.play();
      } else {
        _player.seek(Duration.zero);
        _player.pause();
      }
    }
  }

  /// Opens the file or web address at [path], without playing it.
  Future<void> open(String path, {Duration? startAt}) async {
    final address = _address = audioUri(path);
    await _player.setAudioSource(
      AudioSource.uri(address),
      initialPosition: startAt,
    );
    await _applyLoopMode();
  }

  Future<void> play() => _player.play();
  Future<void> pause() => _player.pause();

  Future<void> seek(Duration position) async {
    await _player.seek(position);
    if (_isInPlayer) _position = _player.position;
    notifyListeners();
  }

  /// Pauses or plays. The system or another audio may have closed this one in the
  /// meantime, so it is opened again from [path] if needed. [path] is null when
  /// no audio is open.
  Future<void> togglePlaying(String? path) async {
    if (_isPlaying) {
      return _player.pause();
    }
    if (path == null) return;
    final isClosed =
        !_isInPlayer ||
        _player.processingState == ProcessingState.idle ||
        _player.processingState == ProcessingState.completed;
    if (isClosed) {
      try {
        await open(path, startAt: _position);
      } catch (e) {
        debugPrint('Error recovering audio source: $e');
      }
    }
    await _player.play();
  }

  Future<void> stop() => _player.stop();

  void stopAtStart() {
    _player.stop();
    _player.seek(Duration.zero);
    _isPlaying = false;
    _position = Duration.zero;
    notifyListeners();
  }

  void skip(Duration offset) {
    final target = _position + offset;
    _player.seek(
      target < Duration.zero
          ? Duration.zero
          : (target > _duration ? _duration : target),
    );
  }

  /// Jumps to [position], or to the nearest end of the loop if it is outside.
  void seekInsideLoop(Duration position) {
    if (position < _loopStart) {
      _player.seek(_loopStart);
    } else if (position > _loopEnd) {
      _player.seek(_loopEnd);
    } else {
      _player.seek(position);
    }
  }

  void toggleLooping() {
    _isLooping = !_isLooping;
    notifyListeners();
    _applyLoopMode();
  }

  void setLoop(Duration start, Duration end) {
    _loopStart = start;
    _loopEnd = end;
    notifyListeners();
  }

  void startLoopHere() {
    setLoop(_position, _position > _loopEnd ? _duration : _loopEnd);
  }

  void endLoopHere() {
    setLoop(_position < _loopStart ? Duration.zero : _loopStart, _position);
  }

  /// Loops over the whole audio.
  void clearLoop() {
    final duration = _isInPlayer ? _player.duration : null;
    setLoop(Duration.zero, duration ?? _duration);
  }

  Future<void> _applyLoopMode() =>
      _player.setLoopMode(_isLooping ? LoopMode.one : LoopMode.off);

  /// The player itself keeps running: the whole app shares it.
  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}

/// The address of the audio that is in [player], if any.
Uri? addressOf(AudioPlayer player) => switch (player.audioSource) {
  UriAudioSource(:final uri) => uri,
  _ => null,
};
