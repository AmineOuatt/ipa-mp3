import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../models/models.dart';
import 'download_folder.dart';
import 'file_download.dart';
import 'notification_service.dart';
import 'running_download.dart';
import 'youtube_service.dart';

/// The queue of downloads.
class DownloadService {
  DownloadService._();

  static final instance = DownloadService._();

  static const _maxAtOnce = 2;

  final youtube = YoutubeService();

  final _tasks = <DownloadTask>[];
  final _tasksController = StreamController<List<DownloadTask>>.broadcast();

  /// The downloads in progress, by the ID of their task.
  final _running = <String, RunningDownload>{};

  void Function(SavedAudioEntry entry)? onAudioDownloaded;
  void Function(AudioGroup group)? onGroupCreated;

  Stream<List<DownloadTask>> get tasksStream => _tasksController.stream;
  List<DownloadTask> get tasks => List.unmodifiable(_tasks);

  int get activeCount =>
      _tasks.where((t) => t.status == DownloadStatus.downloading).length;

  Future<void> init() async {
    for (final folder in await DownloadFolder.all()) {
      await folder.stopInterrupted();
    }
  }

  Future<void> enqueueSingleDownload({required Video video}) async => _enqueue(
    DownloadTask(
      id: video.id.value,
      url: video.url,
      title: video.title,
      author: video.author,
      thumbnailUrl: video.thumbnails.mediumResUrl,
      duration: video.duration,
    ),
  );

  Future<void> enqueueSingleSurahDownload({
    required String reciterName,
    required dynamic surah,
    required String audioUrl,
  }) async => _enqueue(
    DownloadTask(
      id: 'quran_${reciterName}_${surah['id']}',
      url: audioUrl,
      title: '$reciterName - ${surah['name']}',
      author: reciterName,
      groupName: reciterName,
    ),
  );

  /// Downloads the videos that the phone does not have yet. Returns how many are
  /// `skipped`, and how many are `remaining`.
  Future<Map<String, int>> enqueuePlaylistDownload({
    required Playlist playlist,
    required List<Video> videos,
    required String customFolderName,
  }) async {
    final id = playlist.id.value;
    final existing = await DownloadFolder.forPlaylist(id);
    final name = existing?.name ?? customFolderName;
    final folder = await DownloadFolder.named(name);
    final knownItems = await folder.items();
    onGroupCreated?.call(AudioGroup(id: id, name: name));

    final digits = max(3, '${videos.length}'.length);
    String prefix(int index) => '$index'.padLeft(digits, '0');

    return _enqueueFolder(
      folder,
      playlistId: id,
      title: playlist.title,
      tasks: [
        for (final (i, video) in videos.indexed)
          DownloadTask(
            id: video.id.value,
            url: video.url,
            title: video.title,
            author: video.author,
            thumbnailUrl: video.thumbnails.mediumResUrl,
            duration: video.duration,
            targetGroupId: id,
            groupName: name,
            playlistIndex: i + 1,
            customFilename: '${prefix(i + 1)} - ${safeFilename(video.title)}',
          ),
      ],
      findFile: (task) async {
        final known = knownItems[task.id];
        final knownName = known?['filename'] as String?;
        if (known?['status'] == 'done' && knownName != null) {
          final file = folder.file(knownName);
          final isDone = await file.exists() && await file.length() > 1000;
          return (name: knownName, isDone: isDone);
        }
        final file = await folder.fileStartingWith(
          '${prefix(task.playlistIndex!)} - ',
        );
        return file != null && await file.length() > 1000
            ? (name: filenameOf(file.path), isDone: true)
            : (name: knownName ?? '${task.customFilename}.m4a', isDone: false);
      },
    );
  }

  /// Like [enqueuePlaylistDownload], for the surahs of a reciter.
  Future<Map<String, int>> enqueueQuranReciterDownload({
    required String reciterName,
    required String serverUrl,
    required List<dynamic> suwarToDownload,
    required String customFolderName,
  }) async {
    final id = 'quran_$reciterName';
    final existing = await DownloadFolder.forPlaylist(id);
    final name = existing?.name ?? customFolderName;
    final folder = await DownloadFolder.named(name);
    onGroupCreated?.call(AudioGroup(id: id, name: name));

    return _enqueueFolder(
      folder,
      playlistId: id,
      title: reciterName,
      tasks: [
        for (final surah in suwarToDownload)
          DownloadTask(
            id: 'quran_${reciterName}_${surah['id']}',
            url: '$serverUrl${'${surah['id']}'.padLeft(3, '0')}.mp3',
            title: '$reciterName - ${surah['name']}',
            author: reciterName,
            targetGroupId: id,
            groupName: name,
            playlistIndex: int.parse('${surah['id']}'),
            customFilename:
                '${'${surah['id']}'.padLeft(3, '0')} - '
                '${safeFilename(surah['name'])}',
          ),
      ],
      findFile: (task) async {
        final name = '${task.customFilename}.mp3';
        final file = folder.file(name);
        final isDone = await file.exists() && await file.length() > 50000;
        return (name: name, isDone: isDone);
      },
    );
  }

  void _enqueue(DownloadTask task) {
    final existing = _find(task.id);
    if (existing == null) {
      _tasks.add(task);
    } else if (existing.isActive) {
      return;
    } else {
      _restart(existing);
    }
    _notify();
    _processQueue();
  }

  Future<Map<String, int>> _enqueueFolder(
    DownloadFolder folder, {
    required String playlistId,
    required String title,
    required List<DownloadTask> tasks,
    required Future<({String name, bool isDone})> Function(DownloadTask)
    findFile,
  }) async {
    final items = <Map<String, dynamic>>[];
    final newTasks = <DownloadTask>[];
    var skipped = 0;

    for (final task in tasks) {
      final file = await findFile(task);
      items.add({
        'index': task.playlistIndex,
        'videoId': task.id,
        'title': task.title,
        'filename': file.name,
        'status': file.isDone ? 'done' : 'pending',
      });
      final existing = _find(task.id);
      if (file.isDone) {
        skipped++;
        _addToLibrary(task, folder.file(file.name).path);
      } else if (existing == null) {
        newTasks.add(task);
      } else if (!existing.isActive && !existing.isCompleted) {
        _restart(existing);
      }
    }

    _tasks.addAll(newTasks);
    await folder.savePlaylist(playlistId, title, items);
    _notify();
    _processQueue();
    return {'skipped': skipped, 'remaining': tasks.length - skipped};
  }

  DownloadTask? _find(String taskId) =>
      _tasks.where((task) => task.id == taskId).firstOrNull;

  void _restart(DownloadTask task) {
    task.status = DownloadStatus.pending;
    task.progress = 0;
    task.error = null;
  }

  void _processQueue() {
    final free = _maxAtOnce - activeCount;
    if (free > 0) {
      _tasks
          .where((task) => task.status == DownloadStatus.pending)
          .take(free)
          .toList()
          .forEach(_start);
    }
  }

  Future<void> _start(DownloadTask task) async {
    _setStatus(task, DownloadStatus.downloading);
    _notify();
    final download = _running[task.id] = RunningDownload(task, _notify);

    try {
      final folder = await DownloadFolder.named(task.groupName);
      await folder.create();
      final path = folder.file(_filename(task)).path;
      final isYoutube =
          task.url.contains('youtube.com') || task.url.contains('youtu.be');
      final file = isYoutube
          ? await youtube.download(download, path)
          : await downloadFile(download, path);
      if (file != null) {
        task.savedFilePath = file.path;
        task.progress = 1;
        _setStatus(task, DownloadStatus.completed);
        _addToLibrary(task, file.path);
      }
    } catch (e) {
      if (!download.isStopped) {
        debugPrint('Download error for ${task.title}: $e');
        _setStatus(task, DownloadStatus.failed);
        task.error = '$e'.replaceFirst('Exception: ', '');
      }
    } finally {
      if (_running[task.id] == download) _running.remove(task.id);
      _notify();
      _processQueue();
    }
  }

  /// The name of the file of [task], without its extension.
  String _filename(DownloadTask task) =>
      task.customFilename ?? safeFilename(task.title);

  void _setStatus(DownloadTask task, DownloadStatus status) {
    task.status = status;
    if (task.groupName != null) {
      DownloadFolder.named(task.groupName).then((f) => f.saveStatus(task));
    }
  }

  void _addToLibrary(DownloadTask task, String path) => onAudioDownloaded?.call(
    SavedAudioEntry(
      path: path,
      name: task.title,
      segments: [],
      groupId: task.targetGroupId,
      sourceReciterName: task.author,
      playlistIndex: task.playlistIndex,
    ),
  );

  Future<void> stopTask(String taskId) async {
    final task = _find(taskId);
    if (task != null && !task.isCompleted) {
      _setStatus(task, DownloadStatus.stopped);
      await _running.remove(taskId)?.stop();
      _notify();
      _processQueue();
    }
  }

  Future<void> stopAll() async {
    for (final task in _tasks.where((task) => task.isActive)) {
      _setStatus(task, DownloadStatus.stopped);
    }
    final running = _running.values.toList();
    _running.clear();
    await Future.wait([for (final download in running) download.stop()]);
    _notify();
  }

  Future<void> resumeTask(String taskId) async =>
      _resume(_tasks.where((task) => task.id == taskId));

  Future<void> resumeAll() async => _resume(_tasks);

  void _resume(Iterable<DownloadTask> tasks) {
    for (final task in tasks) {
      if (task.isStopped || task.isFailed) {
        _setStatus(task, DownloadStatus.pending);
        task.error = null;
      }
    }
    _notify();
    _processQueue();
  }

  /// Forgets a download, and deletes what it had received so far.
  Future<void> removeTask(String taskId) async {
    await stopTask(taskId);
    final task = _find(taskId);
    if (task == null) {
      return;
    }
    _tasks.remove(task);
    _notify();
    final folder = await DownloadFolder.named(task.groupName);
    for (final extension in ['m4a', 'mp3', 'mp4', 'webm']) {
      final part = folder.file('${_filename(task)}.$extension.part');
      try {
        if (await part.exists()) {
          await part.delete();
        }
      } catch (_) {}
    }
    if (task.groupName != null) {
      await folder.removeItem(taskId);
    }
  }

  void clearCompleted() {
    _tasks.removeWhere((task) => task.isCompleted);
    _notify();
  }

  void _notify() {
    _tasksController.add(tasks);

    final active = _tasks.where((task) => task.isActive);
    if (active.isEmpty) {
      NotificationService().cancelDownload();
      return;
    }
    final done = _tasks.where((task) => task.isCompleted).length;
    final progress =
        active.map((task) => task.progress).reduce((a, b) => a + b) /
        active.length;
    final percent = (progress * 100).toInt();
    NotificationService().showDownload(
      title: 'Downloading audio ($done/${_tasks.length})',
      subtitle: '$percent% - ${active.first.title}',
      progress: percent,
    );
  }
}
