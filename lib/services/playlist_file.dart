import 'dart:convert';
import 'dart:io';

/// The `.playlist.json` file of a download folder. It lists the audios of the
/// folder and which ones are done, so that a download can go on later.
class PlaylistFile {
  PlaylistFile(this.folder) : _file = File('${folder.path}/.playlist.json');

  final Directory folder;
  final File _file;

  /// Returns null when the folder has no such file.
  Future<Map<String, dynamic>?> read() async {
    if (!await _file.exists()) return null;
    return jsonDecode(await _file.readAsString()) as Map<String, dynamic>;
  }

  Future<void> create({
    required String playlistId,
    required String playlistTitle,
    required List<Map<String, dynamic>> items,
  }) async {
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    await _write({
      'playlistId': playlistId,
      'playlistTitle': playlistTitle,
      'totalItems': items.length,
      'updatedAt': _now,
      'items': items,
    });
  }

  /// Lets [change] edit the list of audios. It returns whether to save it.
  /// Does nothing when the folder has no such file.
  Future<void> update(
    bool Function(List<Map<String, dynamic>> items) change,
  ) async {
    final data = await read();
    if (data == null) return;

    final items = (data['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    if (change(items)) {
      await _write({...data, 'items': items, 'updatedAt': _now});
    }
  }

  String get _now => DateTime.now().toIso8601String();

  Future<void> _write(Map<String, dynamic> data) async {
    await _file.writeAsString(jsonEncode(data), flush: true);
  }
}
