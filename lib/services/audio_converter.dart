import 'dart:async';

import 'package:ffmpeg_kit_flutter_new_min/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new_min/return_code.dart';

/// Changes an audio into what the speech model can read. The tests use a
/// simple one, because FFmpeg needs a real phone.
abstract interface class AudioConverter {
  /// Writes the sound of [source] in [target], as a 16 kHz mono WAV file.
  Future<void> toWav(String source, String target);

  /// Stops [toWav], which then fails.
  Future<void> cancel();
}

class FfmpegConverter implements AudioConverter {
  int? _session;

  @override
  Future<void> toWav(String source, String target) async {
    final done = Completer<ReturnCode?>();
    final session = await FFmpegKit.executeWithArgumentsAsync([
      '-y',
      '-i',
      source,
      // Only the sound: an MP4 has a video, and an MP3 may have a picture.
      '-vn',
      '-ar',
      '16000',
      '-ac',
      '1',
      '-c:a',
      'pcm_s16le',
      target,
    ], (session) async => done.complete(await session.getReturnCode()));
    _session = session.getSessionId();

    final code = await done.future;
    _session = null;
    if (!ReturnCode.isSuccess(code)) {
      throw Exception('The audio could not be converted (code $code)');
    }
  }

  @override
  Future<void> cancel() async {
    final session = _session;
    if (session != null) await FFmpegKit.cancel(session);
  }
}
