import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../models/models.dart';
import '../../../../services/audio_converter.dart';
import '../../../../services/recitation_model.dart';
import '../../../../services/wav_file.dart';

/// Temporary, for phase 3 of the auto-split plan: shows what the model hears
/// in the open audio, and how long it takes. Phase 7 removes it.
class ModelTestButton extends StatefulWidget {
  final SavedAudioEntry? audio;

  const ModelTestButton({super.key, required this.audio});

  @override
  State<ModelTestButton> createState() => _ModelTestButtonState();
}

class _ModelTestButtonState extends State<ModelTestButton> {
  String? _status;

  Future<void> _test() async {
    final audio = widget.audio!;
    final folder = await getTemporaryDirectory();
    final wav = '${folder.path}/model-test.wav';
    final clock = Stopwatch()..start();
    final words = <String>[];
    var result = '';
    RecitationModel? model;
    try {
      _show('Converting...');
      await FfmpegConverter().toWav(audio.path, wav);
      final converted = clock.elapsed;
      model = await SherpaRecitationModel.open();
      final started = clock.elapsed;

      final file = WavFile.open(wav);
      final length = file.length;
      file.close();
      const piece = 20 * WavFile.sampleRate;
      for (var from = 0; from < length; from += piece) {
        _show('${from * 100 ~/ length}%');
        final heard = await model.listen(wav, from, from + piece);
        words.addAll(heard.map((word) => word.text));
      }
      result =
          'Audio: ${length ~/ WavFile.sampleRate} s\n'
          'Converting: $converted\n'
          'Opening the model: ${started - converted}\n'
          'Listening: ${clock.elapsed - started}';
    } catch (e) {
      result = 'Error: $e';
    } finally {
      await model?.close();
      if (File(wav).existsSync()) File(wav).deleteSync();
    }
    debugPrint('MODEL TEST\n$result\n${words.join(' ')}');
    if (!mounted) return;
    setState(() => _status = null);
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(result, style: const TextStyle(fontSize: 13)),
        content: SingleChildScrollView(
          child: Text(words.join(' '), textDirection: TextDirection.rtl),
        ),
      ),
    );
  }

  void _show(String status) {
    if (mounted) setState(() => _status = status);
  }

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: widget.audio == null || _status != null ? null : _test,
    child: Text(_status ?? 'Test the model'),
  );
}
