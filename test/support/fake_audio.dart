import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:just_audio_platform_interface/just_audio_platform_interface.dart';

/// Length of every audio "loaded" by [FakePlayer].
const audioLength = Duration(seconds: 60);

/// Stands in for the native audio player, so tests need no device.
class FakeJustAudio extends JustAudioPlatform {
  late FakePlayer player;

  @override
  Future<AudioPlayerPlatform> init(InitRequest request) async =>
      player = FakePlayer(request.id);

  @override
  Future<DisposePlayerResponse> disposePlayer(
    DisposePlayerRequest request,
  ) async => DisposePlayerResponse();

  @override
  Future<DisposeAllPlayersResponse> disposeAllPlayers(
    DisposeAllPlayersRequest request,
  ) async => DisposeAllPlayersResponse();
}

class FakePlayer extends AudioPlayerPlatform {
  FakePlayer(super.id);

  final _events = StreamController<PlaybackEventMessage>.broadcast();
  Completer<void>? _playing;

  /// The address of the audio that is open.
  String? source;

  /// Commands received from the app, for example `seek 1000`.
  final log = <String>[];

  /// Moves playback to [position], as if the audio had played up to there.
  void moveTo(
    Duration position, [
    ProcessingStateMessage state = ProcessingStateMessage.ready,
  ]) {
    _events.add(
      PlaybackEventMessage(
        processingState: state,
        updateTime: DateTime.now(),
        updatePosition: position,
        bufferedPosition: audioLength,
        duration: audioLength,
        icyMetadata: null,
        currentIndex: 0,
        androidAudioSessionId: null,
      ),
    );
  }

  @override
  Stream<PlaybackEventMessage> get playbackEventMessageStream => _events.stream;

  @override
  Future<LoadResponse> load(LoadRequest request) async {
    log.add('load');
    final message =
        request.audioSourceMessage as ConcatenatingAudioSourceMessage;
    source = (message.children.single as UriAudioSourceMessage).uri;
    moveTo(request.initialPosition ?? Duration.zero);
    return LoadResponse(duration: audioLength);
  }

  /// Like the real player, only returns once playback is paused.
  @override
  Future<PlayResponse> play(PlayRequest request) async {
    log.add('play');
    await (_playing = Completer<void>()).future;
    return PlayResponse();
  }

  @override
  Future<PauseResponse> pause(PauseRequest request) async {
    log.add('pause');
    _playing?.complete();
    _playing = null;
    return PauseResponse();
  }

  @override
  Future<SeekResponse> seek(SeekRequest request) async {
    final position = request.position ?? Duration.zero;
    log.add('seek ${position.inMilliseconds}');
    moveTo(position);
    return SeekResponse();
  }

  @override
  Future<SetVolumeResponse> setVolume(SetVolumeRequest request) async =>
      SetVolumeResponse();

  @override
  Future<SetSpeedResponse> setSpeed(SetSpeedRequest request) async =>
      SetSpeedResponse();

  @override
  Future<SetPitchResponse> setPitch(SetPitchRequest request) async =>
      SetPitchResponse();

  @override
  Future<SetSkipSilenceResponse> setSkipSilence(
    SetSkipSilenceRequest request,
  ) async => SetSkipSilenceResponse();

  @override
  Future<SetLoopModeResponse> setLoopMode(SetLoopModeRequest request) async =>
      SetLoopModeResponse();

  @override
  Future<SetShuffleModeResponse> setShuffleMode(
    SetShuffleModeRequest request,
  ) async => SetShuffleModeResponse();

  @override
  Future<SetShuffleOrderResponse> setShuffleOrder(
    SetShuffleOrderRequest request,
  ) async => SetShuffleOrderResponse();

  @override
  Future<DisposeResponse> dispose(DisposeRequest request) async =>
      DisposeResponse();
}

/// Stands in for the system file picker. Leave [path] null to cancel.
class FakeFilePicker extends FilePicker {
  String? path;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = false,
    int compressionQuality = 0,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async {
    final path = this.path;
    if (path == null) {
      return null;
    }
    final name = path.split(RegExp(r'[\\/]')).last;
    return FilePickerResult([PlatformFile(path: path, name: name, size: 1)]);
  }
}
