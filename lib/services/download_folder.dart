import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/models.dart';

/// Removes from [name] what a file name may not contain.
String safeFilename(String name) => name
    .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// The last part of a path.
String filenameOf(String path) => path.split(RegExp(r'[\\/]')).last;

/// A folder of downloaded files, with the `.playlist.json` file that remembers
/// which files belong in it.
class DownloadFolder {
  DownloadFolder._(this._directory);

  final Directory _directory;

  static Future<Directory> _root() async {
    final documents = await getApplicationDocumentsDirectory();
    return Directory('${documents.path}/audios');
  }

  /// The folder called [name]. Without a name, the one for single files.
  static Future<DownloadFolder> named(String? name) async {
    final root = await _root();
    return DownloadFolder._(
      name == null || name.isEmpty
          ? root
          : Directory('${root.path}/${safeFilename(name)}'),
    );
  }

  static Future<List<DownloadFolder>> all() async {
    final root = await _root();
    if (!await root.exists()) {
      return [];
    }
    return [
      await for (final entry in root.list())
        if (entry is Directory) DownloadFolder._(entry),
    ];
  }

  /// The folder that already holds the playlist or the reciter [playlistId].
  static Future<DownloadFolder?> forPlaylist(String playlistId) async {
    for (final folder in await all()) {
      if ((await folder._read())?['playlistId'] == playlistId) {
        return folder;
      }
    }
    return null;
  }

  String get name => filenameOf(_directory.path);

  File get _playlist => file('.playlist.json');

  /// The last change of each `.playlist.json`. Every change waits for the one
  /// before, so that none is lost when two downloads end together.
  static final _changes = <String, Future<void>>{};

  Future<void> _inTurn(Future<void> Function() change) {
    final path = _playlist.path;
    final previous = _changes[path] ?? Future<void>.value();
    return _changes[path] = previous.then((_) async {
      try {
        await change();
      } catch (e) {
        debugPrint('Error writing .playlist.json: $e');
      }
    });
  }

  File file(String name) => File('${_directory.path}/$name');

  Future<void> create() => _directory.create(recursive: true);

  /// The file whose name starts with [start], unless it is still incomplete.
  Future<File?> fileStartingWith(String start) async {
    if (!await _directory.exists()) {
      return null;
    }
    return _directory.listSync().whereType<File>().where((file) {
      final name = filenameOf(file.path);
      return name.startsWith(start) && !name.endsWith('.part');
    }).firstOrNull;
  }

  /// What `.playlist.json` says about each video or surah, by its ID.
  Future<Map<String, Map<String, dynamic>>> items() async => {
    for (final item in _itemsOf(await _read() ?? {}))
      if (item['videoId'] != null) '${item['videoId']}': item,
  };

  Future<void> savePlaylist(
    String id,
    String title,
    List<Map<String, dynamic>> items,
  ) => _inTurn(() async {
    await create();
    await _write({
      'playlistId': id,
      'playlistTitle': title,
      'totalItems': items.length,
      'updatedAt': _now(),
      'items': items,
    });
  });

  Future<void> saveStatus(DownloadTask task) => _changeItems((items) {
    final saved = task.savedFilePath;
    final changes = {
      'filename': saved != null
          ? filenameOf(saved)
          : '${task.customFilename ?? task.title}.m4a',
      'status': task.isCompleted ? 'done' : task.status.name,
    };
    final item = items
        .where(
          (item) =>
              item['videoId'] == task.id ||
              (task.playlistIndex != null &&
                  item['index'] == task.playlistIndex),
        )
        .firstOrNull;
    if (item != null) {
      item.addAll(changes);
    } else {
      items.add({
        'index': task.playlistIndex ?? (items.length + 1),
        'videoId': task.id,
        'title': task.title,
        ...changes,
      });
    }
  });

  Future<void> removeItem(String id) =>
      _changeItems((items) => items.removeWhere((it) => it['videoId'] == id));

  /// Marks as stopped the downloads that ended because the app was closed.
  Future<void> stopInterrupted() async {
    bool isInterrupted(Map<String, dynamic> item) =>
        item['status'] == 'downloading';
    if (_itemsOf(await _read() ?? {}).any(isInterrupted)) {
      await _changeItems((items) {
        for (final item in items.where(isInterrupted)) {
          item['status'] = 'stopped';
        }
      });
    }
  }

  Future<void> _changeItems(
    void Function(List<Map<String, dynamic>> items) change,
  ) => _inTurn(() async {
    final data = await _read();
    if (data != null) {
      final items = _itemsOf(data);
      change(items);
      await _write({...data, 'updatedAt': _now(), 'items': items});
    }
  });

  static List<Map<String, dynamic>> _itemsOf(Map<String, dynamic> data) =>
      (data['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];

  /// Null when the file does not exist or cannot be read.
  Future<Map<String, dynamic>?> _read() async {
    try {
      return await _playlist.exists()
          ? jsonDecode(await _playlist.readAsString()) as Map<String, dynamic>
          : null;
    } catch (_) {
      return null;
    }
  }

  /// Writes beside the file first, so that it is never half written.
  Future<void> _write(Map<String, dynamic> data) async {
    final next = file('.playlist.json.new');
    await next.writeAsString(jsonEncode(data), flush: true);
    await next.rename(_playlist.path);
  }

  static String _now() => DateTime.now().toIso8601String();
}
