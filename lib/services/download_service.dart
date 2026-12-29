import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart'
    show Playlist, StreamInfo, Video;

import '../core/utils/file_names.dart';
import '../models/models.dart';
import 'notification_service.dart';
import 'playlist_file.dart';
import 'youtube_service.dart';

/// Downloads audios into the app, a few at a time.
class DownloadService {
  static final DownloadService instance = DownloadService._();

  DownloadService._();

  static const _maxConcurrentDownloads = 2;

  /// Smaller files are not taken for a finished recitation.
  static const _minSurahBytes = 50000;
  static const _minTrackBytes = 1000;

  /// How long YouTube has to send the first bytes of a stream.
  static const _firstBytesTimeout = Duration(milliseconds: 3500);

  final YoutubeService youtube = YoutubeService();
  final List<DownloadTask> _tasks = [];
  final StreamController<List<DownloadTask>> _tasksController =
      StreamController<List<DownloadTask>>.broadcast();

  /// The downloads that are running, by the id of their task.
  final Map<String, _RunningDownload> _running = {};

  /// Receives an audio that is now on the phone, and the address it comes from.
  /// The address is null if the file was there before.
  void Function(SavedAudioEntry entry, String? url)? onAudioDownloaded;
  void Function(AudioGroup group)? onGroupCreated;

  Stream<List<DownloadTask>> get tasksStream => _tasksController.stream;
  List<DownloadTask> get tasks => List.unmodifiable(_tasks);

  int get activeCount =>
      _tasks.where((t) => t.status == DownloadStatus.downloading).length;

  static String surahTaskId(String reciterName, Object? surahId) =>
      'quran_${reciterName}_$surahId';

  DownloadTask? findTask(String id) =>
      _tasks.where((task) => task.id == id).firstOrNull;

  /// The download of the audio at [url], if any.
  DownloadTask? findTaskOf(String url) =>
      _tasks.where((task) => task.url == url).firstOrNull;

  /// Waits until [task] is done, or was stopped, or has failed.
  Future<void> whenFinished(DownloadTask task) async {
    while (task.isActive) {
      await tasksStream.first;
    }
  }

  /// Marks the downloads that were cut off by closing the app as stopped.
  Future<void> init() async {
    try {
      for (final folder in await _downloadFolders()) {
        try {
          await PlaylistFile(folder).update((items) {
            final cutOff = items
                .where((item) => item['status'] == 'downloading')
                .toList();
            for (final item in cutOff) {
              item['status'] = 'stopped';
            }
            return cutOff.isNotEmpty;
          });
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Error initializing DownloadService: $e');
    }
  }

  // Folders

  /// The folder called [name], or the one of all downloads without a name.
  Future<Directory> _folder([String? name]) async {
    final documents = await getApplicationDocumentsDirectory();
    final audios = '${documents.path}/audios';
    return Directory(
      name == null || name.isEmpty
          ? audios
          : '$audios/${sanitizeFilename(name)}',
    );
  }

  Future<List<Directory>> _downloadFolders() async {
    final audios = await _folder();
    if (!await audios.exists()) return [];
    return (await audios.list().toList()).whereType<Directory>().toList();
  }

  Future<Directory?> _findPlaylistFolder(String playlistId) async {
    try {
      for (final folder in await _downloadFolders()) {
        try {
          final playlist = await PlaylistFile(folder).read();
          if (playlist?['playlistId'] == playlistId) return folder;
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Error searching for playlist folder: $e');
    }
    return null;
  }

  // Adding downloads

  Future<void> enqueueSingleDownload({required Video video}) async {
    _enqueue(
      DownloadTask(
        id: video.id.value,
        url: video.url,
        title: video.title,
        author: video.author,
      ),
    );
  }

  Future<void> enqueueSingleSurahDownload({
    required String reciterName,
    required dynamic surah,
    required String audioUrl,
    Reading? reading,
  }) async {
    _enqueue(
      DownloadTask(
        id: surahTaskId(reciterName, surah['id']),
        url: audioUrl,
        title: '$reciterName - ${surah['name']}',
        author: reciterName,
        groupName: reciterName,
        reading: reading,
      ),
    );
  }

  /// Downloads exactly the recitation that [audio] plays from the internet,
  /// which then becomes the audio of the library. Goes on if it was stopped.
  Future<DownloadTask> downloadOnlineAudio(SavedAudioEntry audio) async {
    final url = audio.path;
    final reciter = audio.sourceReciterName?.trim() ?? '';
    final surah = audio.sourceSurahName?.trim() ?? '';
    final hasSource = reciter.isNotEmpty && surah.isNotEmpty;
    final title = hasSource ? '$reciter - $surah' : audio.name;
    final filename = recitationFilename(title, url);
    final sameFiles = [
      '${(await _folder(reciter)).path}/$filename.mp3',
      if (hasSource)
        ...await _surahFiles(reciter, surah, audio.sourceSurahId ?? ''),
    ];

    final existing = findTaskOf(url);
    if (existing != null && !existing.isCompleted) {
      await resumeTask(existing.id);
      return existing;
    }
    _tasks.remove(existing);
    final task = DownloadTask(
      id: url,
      url: url,
      title: title,
      author: reciter,
      groupName: reciter.isEmpty ? null : reciter,
      customFilename: filename,
      reading: audio.sourceReading,
      sameFiles: sameFiles,
    );
    _enqueue(task);
    return task;
  }

  /// Where the Quran browser saves a surah, alone or with all the others.
  Future<List<String>> _surahFiles(
    String reciter,
    String surah,
    String id,
  ) async {
    final folder = await _folder(reciter);
    final playlist = await _findPlaylistFolder('quran_$reciter');
    final alone = sanitizeFilename('$reciter - $surah');
    final numbered = '${id.padLeft(3, '0')} - ${sanitizeFilename(surah)}';
    return [
      for (final path in {folder.path, ?playlist?.path})
        for (final name in [alone, numbered]) '$path/$name.mp3',
    ];
  }

  /// Adds [task], or starts it again if it was already added.
  void _enqueue(DownloadTask task) {
    final existing = findTaskOf(task.url) ?? findTask(task.id);
    if (existing == null) {
      _tasks.add(task);
    } else if (existing.isActive) {
      return;
    } else if (existing.url == task.url) {
      _restart(existing);
    } else {
      // Another recitation of the same surah.
      _tasks[_tasks.indexOf(existing)] = task;
    }
    _notify();
    _processQueue();
  }

  void _restart(DownloadTask task) {
    task.status = DownloadStatus.pending;
    task.progress = 0.0;
    task.error = null;
  }

  /// Downloads a playlist into its own folder. Returns how many tracks were
  /// `skipped` because they are on the phone, and how many are `remaining`.
  Future<Map<String, int>> enqueuePlaylistDownload({
    required Playlist playlist,
    required List<Video> videos,
    required String customFolderName,
  }) async {
    final playlistId = playlist.id.value;
    final existingFolder = await _findPlaylistFolder(playlistId);
    final folderName = existingFolder == null
        ? customFolderName
        : filenameOf(existingFolder.path);
    final savedItems = await _savedItems(existingFolder);

    final folder = await _folder(folderName);
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    onGroupCreated?.call(AudioGroup(id: playlistId, name: folderName));

    final numberLength = max(3, videos.length.toString().length);
    final tracks = <_FolderTrack>[];
    for (final (i, video) in videos.indexed) {
      final number = '${i + 1}'.padLeft(numberLength, '0');
      final filename = '$number - ${sanitizeFilename(video.title)}';
      final savedItem = savedItems[video.id.value];
      final finished = await _findFinishedTrack(folder, number, savedItem);

      tracks.add((
        task: DownloadTask(
          id: video.id.value,
          url: video.url,
          title: video.title,
          author: video.author,
          targetGroupId: playlistId,
          groupName: folderName,
          playlistIndex: i + 1,
          customFilename: filename,
        ),
        filename:
            finished ?? savedItem?['filename']?.toString() ?? '$filename.m4a',
        isDone: finished != null,
      ));
    }

    return _enqueueFolder(
      folder,
      playlistId: playlistId,
      playlistTitle: playlist.title,
      tracks: tracks,
    );
  }

  /// What the playlist file of [folder] says about each video, by its id.
  Future<Map<String, Map>> _savedItems(Directory? folder) async {
    if (folder == null) return {};
    try {
      final items = (await PlaylistFile(folder).read())?['items'];
      return {
        for (final item in (items as List? ?? []).whereType<Map>())
          '${item['videoId']}': item,
      };
    } catch (_) {
      return {};
    }
  }

  /// The name of the file of a track that is already on the phone, if any.
  Future<String?> _findFinishedTrack(
    Directory folder,
    String number,
    Map? savedItem,
  ) async {
    final savedName = savedItem?['filename']?.toString();
    if (savedItem?['status'] == 'done' && savedName != null) {
      final file = File('${folder.path}/$savedName');
      final isDone =
          await file.exists() && await file.length() > _minTrackBytes;
      return isDone ? savedName : null;
    }

    final file = folder.listSync().whereType<File>().where((file) {
      final name = filenameOf(file.path);
      return name.startsWith('$number - ') && !name.endsWith('.part');
    }).firstOrNull;
    return file != null && file.lengthSync() > _minTrackBytes
        ? filenameOf(file.path)
        : null;
  }

  /// Downloads all the suwar of a reciter into a folder. Returns the same as
  /// [enqueuePlaylistDownload].
  Future<Map<String, int>> enqueueQuranReciterDownload({
    required String reciterName,
    required String serverUrl,
    required List<dynamic> suwarToDownload,
    String? customFolderName,
    Reading? reading,
  }) async {
    final playlistId = 'quran_$reciterName';
    final existingFolder = await _findPlaylistFolder(playlistId);
    final folderName = existingFolder == null
        ? customFolderName ?? reciterName
        : filenameOf(existingFolder.path);

    onGroupCreated?.call(AudioGroup(id: playlistId, name: folderName));

    final folder = await _folder(folderName);
    final tracks = <_FolderTrack>[];
    for (final (i, surah) in suwarToDownload.indexed) {
      final id = surah['id'].toString();
      final index = int.tryParse(id) ?? (i + 1);
      final number = index.toString().padLeft(3, '0');
      final filename = '$number - ${sanitizeFilename(surah['name'])}';
      final title = '$reciterName - ${surah['name']}';
      // A surah that was downloaded alone has its title as its name.
      final finished = await _findFinishedSurah(folder, [
        '$filename.mp3',
        '${sanitizeFilename(title)}.mp3',
      ]);

      tracks.add((
        task: DownloadTask(
          id: surahTaskId(reciterName, id),
          url: '$serverUrl${id.padLeft(3, '0')}.mp3',
          title: title,
          author: reciterName,
          targetGroupId: playlistId,
          groupName: folderName,
          playlistIndex: index,
          customFilename: filename,
          reading: reading,
        ),
        filename: finished ?? '$filename.mp3',
        isDone: finished != null,
      ));
    }

    return _enqueueFolder(
      folder,
      playlistId: playlistId,
      playlistTitle: reciterName,
      tracks: tracks,
    );
  }

  /// The first of [filenames] that is a finished file in [folder], if any.
  Future<String?> _findFinishedSurah(
    Directory folder,
    List<String> filenames,
  ) async {
    for (final filename in filenames) {
      final file = File('${folder.path}/$filename');
      if (await file.exists() && await file.length() > _minSurahBytes) {
        return filename;
      }
    }
    return null;
  }

  /// Adds the tracks that are not done, and notes them all in the folder.
  Future<Map<String, int>> _enqueueFolder(
    Directory folder, {
    required String playlistId,
    required String playlistTitle,
    required List<_FolderTrack> tracks,
  }) async {
    final newTasks = <DownloadTask>[];
    for (final (:task, :filename, :isDone) in tracks) {
      if (isDone) {
        _createAudioEntry(task, '${folder.path}/$filename', null);
        continue;
      }
      final index = _tasks.indexWhere((other) => other.id == task.id);
      if (index == -1) {
        newTasks.add(task);
      } else if (!_tasks[index].isActive) {
        // The old one may belong to another folder.
        _tasks[index] = task;
      }
    }
    _tasks.addAll(newTasks);

    try {
      await PlaylistFile(folder).create(
        playlistId: playlistId,
        playlistTitle: playlistTitle,
        items: [
          for (final (:task, :filename, :isDone) in tracks)
            {
              'index': task.playlistIndex,
              'videoId': task.id,
              'title': task.title,
              'filename': filename,
              'status': isDone ? 'done' : 'pending',
            },
        ],
      );
    } catch (e) {
      debugPrint('Error writing .playlist.json: $e');
    }

    _notify();
    _processQueue();

    final skipped = tracks.where((track) => track.isDone).length;
    return {'skipped': skipped, 'remaining': tracks.length - skipped};
  }

  // Stopping, resuming and removing

  Future<void> stopTask(String taskId) async {
    final task = findTask(taskId);
    if (task == null || task.isCompleted) return;
    await _stop(task);
    _notify();
  }

  Future<void> stopAll() async {
    for (final task in tasks) {
      if (task.isActive) await _stop(task);
    }
    _notify();
  }

  Future<void> _stop(DownloadTask task) async {
    _setTaskStatus(task, DownloadStatus.stopped);

    final running = _running.remove(task.id);
    await running?.subscription?.cancel();
    running?.client?.close();
    try {
      await running?.sink?.flush();
      await running?.sink?.close();
    } catch (_) {}
  }

  Future<void> resumeTask(String taskId) async {
    final task = findTask(taskId);
    if (task == null || !_canResume(task)) return;
    _resume(task);
    _notify();
    _processQueue();
  }

  Future<void> resumeAll() async {
    _tasks.where(_canResume).forEach(_resume);
    _notify();
    _processQueue();
  }

  bool _canResume(DownloadTask task) => task.isStopped || task.isFailed;

  void _resume(DownloadTask task) {
    _setTaskStatus(task, DownloadStatus.pending);
    task.error = null;
  }

  /// Stops a download, and deletes what it left unfinished.
  Future<void> removeTask(String taskId) async {
    await stopTask(taskId);
    final task = findTask(taskId);
    if (task == null) return;
    _tasks.remove(task);

    try {
      final folder = await _folder(task.groupName);
      final path = '${folder.path}/${_filenameWithoutExtension(task)}';
      for (final extension in ['m4a', 'mp3', 'mp4']) {
        final part = File('$path.$extension.part');
        if (await part.exists()) await part.delete();
      }
    } catch (_) {}

    if (task.groupName != null) {
      try {
        await PlaylistFile(await _folder(task.groupName)).update((items) {
          items.removeWhere((item) => item['videoId'] == task.id);
          return true;
        });
      } catch (_) {}
    }
    _notify();
  }

  void clearCompleted() {
    _tasks.removeWhere((t) => t.isCompleted);
    _notify();
  }

  // Following the downloads

  void _notify() {
    _tasksController.add(tasks);
    _updateProgressNotification();
  }

  void _updateProgressNotification() {
    try {
      final active = _tasks.where((t) => t.isActive).toList();
      if (active.isEmpty) {
        NotificationService().cancelDownloadNotification();
        return;
      }

      final completed = _tasks.where((t) => t.isCompleted).length;
      final progress =
          active.map((t) => t.progress).reduce((a, b) => a + b) / active.length;
      final percent = (progress * 100).toInt();

      NotificationService().showDownloadNotification(
        title: 'Downloading audio ($completed/${_tasks.length})',
        subtitle: '$percent% - ${active.first.title}',
        progress: percent,
      );
    } catch (e) {
      debugPrint('Error updating download notification: $e');
    }
  }

  void _setTaskStatus(DownloadTask task, DownloadStatus status) {
    task.status = status;
    _updateTaskInPlaylist(task);
  }

  /// Notes the status of [task] in the playlist file of its folder.
  Future<void> _updateTaskInPlaylist(DownloadTask task) async {
    if (task.groupName == null) return;
    try {
      await PlaylistFile(await _folder(task.groupName)).update((items) {
        final savedPath = task.savedFilePath;
        final filename = savedPath != null
            ? filenameOf(savedPath)
            : '${task.customFilename ?? task.title}.m4a';
        final status = task.isCompleted ? 'done' : task.status.name;

        final item = items
            .where(
              (item) =>
                  item['videoId'] == task.id ||
                  (task.playlistIndex != null &&
                      item['index'] == task.playlistIndex),
            )
            .firstOrNull;
        if (item != null) {
          item['status'] = status;
          item['filename'] = filename;
        } else {
          items.add({
            'index': task.playlistIndex ?? (items.length + 1),
            'videoId': task.id,
            'title': task.title,
            'filename': filename,
            'status': status,
          });
        }
        return true;
      });
    } catch (e) {
      debugPrint('Error updating .playlist.json for task ${task.id}: $e');
    }
  }

  // Downloading

  void _processQueue() {
    final freeSlots = _maxConcurrentDownloads - activeCount;
    if (freeSlots <= 0) return;

    final next = _tasks
        .where((t) => t.status == DownloadStatus.pending)
        .take(freeSlots)
        .toList();
    next.forEach(_startDownload);
  }

  Future<void> _startDownload(DownloadTask task) async {
    _setTaskStatus(task, DownloadStatus.downloading);
    _notify();

    final running = _running[task.id] = _RunningDownload();
    try {
      final folder = await _folder(task.groupName);
      if (!await folder.exists()) {
        await folder.create(recursive: true);
      }

      final path = '${folder.path}/${_filenameWithoutExtension(task)}';
      final isYoutube =
          !task.url.startsWith('http') ||
          task.url.contains('youtube.com') ||
          task.url.contains('youtu.be');
      if (isYoutube) {
        await _downloadFromYoutube(task, path, running);
      } else {
        await _downloadFile(task, '$path.mp3', running);
      }
    } catch (e) {
      if (task.isStopped) return;
      debugPrint('Download error for ${task.title}: $e');
      _setTaskStatus(task, DownloadStatus.failed);
      task.error = e.toString().replaceFirst('Exception: ', '');
      await running.discard();
    } finally {
      running.client?.close();
      if (_running[task.id] == running) _running.remove(task.id);
      _notify();
      _processQueue();
    }
  }

  String _filenameWithoutExtension(DownloadTask task) =>
      task.customFilename ?? sanitizeFilename(task.title);

  /// Downloads a file, and goes on from where it was stopped before.
  Future<void> _downloadFile(
    DownloadTask task,
    String path,
    _RunningDownload running,
  ) async {
    final file = File(path);
    final part = running.part = File('$path.part');
    if (task.sameFiles.isEmpty &&
        await file.exists() &&
        await file.length() > _minSurahBytes) {
      _complete(task, path, isNew: false);
      return;
    }

    final request = http.Request('GET', Uri.parse(task.url));
    int received = await part.exists() ? await part.length() : 0;
    if (received > 0) {
      request.headers['Range'] = 'bytes=$received-';
    }
    final client = running.client = http.Client();
    final response = await client.send(request);
    if (response.statusCode >= 400) {
      throw Exception('HTTP error ${response.statusCode}');
    }

    final goesOn = response.statusCode == 206;
    if (!goesOn) received = 0;
    final contentLength = response.contentLength ?? 0;
    task.totalBytes = contentLength + received;

    final sameFile = await _findSameFile(task);
    if (sameFile != null) {
      if (await part.exists()) await part.delete();
      if (!task.isStopped) _complete(task, sameFile);
      return;
    }

    final sink = running.sink = part.openWrite(
      mode: goesOn ? FileMode.append : FileMode.write,
    );

    await for (final data in response.stream) {
      if (task.isStopped) break;
      received += data.length;
      sink.add(data);
      _reportProgress(task, received, running);
    }
    await sink.flush();
    await sink.close();
    if (task.isStopped) return;

    await _finishFile(part, file);
    _complete(task, path);
  }

  /// The file that is already the audio of [task], if any.
  Future<String?> _findSameFile(DownloadTask task) async {
    for (final path in task.sameFiles) {
      final file = File(path);
      if (await file.exists() && await file.length() == task.totalBytes) {
        return path;
      }
    }
    return null;
  }

  /// Downloads the first stream of a video that YouTube does not block.
  Future<void> _downloadFromYoutube(
    DownloadTask task,
    String pathWithoutExtension,
    _RunningDownload running,
  ) async {
    String? lastError;

    for (final stream in await youtube.findStreams(task.id)) {
      final path = '$pathWithoutExtension.${stream.fileExtension}';
      final file = File(path);
      final part = running.part = File('$path.part');
      final size = stream.size.totalBytes;

      if (await file.exists() && await file.length() >= size) {
        task.downloadedBytes = size;
        task.totalBytes = size;
        _complete(task, path);
        return;
      }

      task.totalBytes = size;
      task.downloadedBytes = 0;
      task.progress = 0.0;
      _notify();

      try {
        final received = await _receiveStream(task, stream, part, running);
        if (received == null) {
          if (await part.exists()) await part.delete();
          lastError =
              'Stream timed out with 0 bytes received (tag ${stream.tag}). Trying alternate stream.';
          continue;
        }
        if (task.isStopped) return;

        if (received > 0 && await part.exists()) {
          await _finishFile(part, file);
          task.downloadedBytes = size;
          _complete(task, path);
          return;
        }
      } catch (e) {
        if (task.isStopped) return;
        lastError = e.toString();
        await running.discard();
      }
    }

    if (!task.isStopped) {
      throw Exception(
        lastError ??
            'YouTube audio stream failed or was blocked by CDN. Please tap retry.',
      );
    }
  }

  /// Writes [stream] into [part]. Returns how many bytes it received, or null
  /// if the first ones did not come in time.
  Future<int?> _receiveStream(
    DownloadTask task,
    StreamInfo stream,
    File part,
    _RunningDownload running,
  ) async {
    if (await part.exists()) await part.delete();
    final sink = running.sink = part.openWrite();

    final started = Completer<bool>();
    final ended = Completer<void>();
    int received = 0;

    final subscription = running.subscription = youtube
        .open(stream)
        .listen(
          (chunk) {
            if (!started.isCompleted) started.complete(true);
            if (task.isStopped) return;
            received += chunk.length;
            sink.add(chunk);
            _reportProgress(task, received, running);
          },
          onError: (Object error) {
            if (!started.isCompleted) started.complete(false);
            if (!ended.isCompleted) ended.completeError(error);
          },
          onDone: () {
            if (!ended.isCompleted) ended.complete();
          },
          cancelOnError: true,
        );

    final hasStarted = await started.future.timeout(
      _firstBytesTimeout,
      onTimeout: () => false,
    );
    if (hasStarted) {
      await ended.future;
    } else {
      await subscription.cancel();
    }
    await sink.flush();
    await sink.close();
    return hasStarted ? received : null;
  }

  void _reportProgress(
    DownloadTask task,
    int received,
    _RunningDownload running,
  ) {
    task.downloadedBytes = received;
    task.progress = task.totalBytes > 0
        ? (received / task.totalBytes).clamp(0.0, 1.0)
        : 0.0;
    if (running.shouldNotify(task.progress)) _notify();
  }

  Future<void> _finishFile(File part, File file) async {
    if (!await part.exists()) return;
    if (await file.exists()) await file.delete();
    await part.rename(file.path);
  }

  /// [isNew] is false if another recitation may have made the file at [path].
  void _complete(DownloadTask task, String path, {bool isNew = true}) {
    task.savedFilePath = path;
    task.progress = 1.0;
    _setTaskStatus(task, DownloadStatus.completed);
    _createAudioEntry(task, path, isNew ? task.url : null);
  }

  void _createAudioEntry(DownloadTask task, String filePath, String? url) {
    onAudioDownloaded?.call(
      SavedAudioEntry(
        path: filePath,
        name: task.title,
        groupId: task.targetGroupId,
        sourceReciterName: task.author,
        playlistIndex: task.playlistIndex,
        sourceReading: task.reading,
      ),
      url,
    );
  }
}

/// A track of a folder, and the name of its file there.
typedef _FolderTrack = ({DownloadTask task, String filename, bool isDone});

/// What a download holds open while it runs, so that it can be stopped.
class _RunningDownload {
  http.Client? client;
  StreamSubscription<List<int>>? subscription;
  IOSink? sink;

  /// Where the audio is written until it is complete.
  File? part;

  double _lastProgress = 0.0;
  int _lastTime = 0;

  /// Whether enough has changed since the last time this was true.
  bool shouldNotify(double progress) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if ((progress - _lastProgress).abs() < 0.01 && now - _lastTime < 100) {
      return false;
    }
    _lastProgress = progress;
    _lastTime = now;
    return true;
  }

  /// Closes everything, and deletes the incomplete file.
  Future<void> discard() async {
    try {
      await subscription?.cancel();
      await sink?.close();
      final part = this.part;
      if (part != null && await part.exists()) await part.delete();
    } catch (_) {}
  }
}
