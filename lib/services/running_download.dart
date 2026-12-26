import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/models.dart';

/// A download in progress: what it has open, so that it can be stopped, and how
/// far it is.
class RunningDownload {
  RunningDownload(this.task, this.onProgress);

  final DownloadTask task;
  final void Function() onProgress;

  http.Client? client;
  StreamSubscription<List<int>>? subscription;
  IOSink? _sink;

  // The task itself may already be waiting for another try.
  final _stopped = Completer<void>();
  bool get isStopped => _stopped.isCompleted;
  Future<void> get stopped => _stopped.future;

  final _sinceProgress = Stopwatch();
  double _lastProgress = 0;

  /// Starts writing to [file], after what it holds if [append] is true.
  void open(File file, {bool append = false}) {
    _sink = file.openWrite(mode: append ? FileMode.append : FileMode.write);
    _sinceProgress
      ..stop()
      ..reset();
    _lastProgress = 0;
  }

  void add(List<int> data) {
    _sink?.add(data);
    task.downloadedBytes += data.length;
    task.progress = task.totalBytes > 0
        ? (task.downloadedBytes / task.totalBytes).clamp(0.0, 1.0)
        : 0.0;

    // The screens are redrawn at most every 100 ms, or for each percent.
    if (!_sinceProgress.isRunning ||
        _sinceProgress.elapsedMilliseconds >= 100 ||
        (task.progress - _lastProgress).abs() >= 0.01) {
      _lastProgress = task.progress;
      _sinceProgress
        ..reset()
        ..start();
      onProgress();
    }
  }

  Future<void> closeFile() async {
    final sink = _sink;
    _sink = null;
    await sink?.flush();
    await sink?.close();
  }

  /// Ends the download, because the user asks for it.
  Future<void> stop() async {
    if (!isStopped) _stopped.complete();
    await close();
  }

  /// Closes everything. What was received stays on the phone.
  Future<void> close() async {
    await subscription?.cancel();
    client?.close();
    try {
      await closeFile();
    } catch (_) {}
  }

  /// Closes everything, and deletes [part].
  Future<void> discard(File part) async {
    await close();
    if (await part.exists()) {
      await part.delete();
    }
  }
}
