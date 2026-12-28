import 'dart:convert';
import 'dart:io';

/// The `.playlist.json` file of a download folder. It lists the audios of the
/// folder and which ones are done, so that a download can go on later.
class PlaylistFile {
  PlaylistFile(this.folder) : _file = File('${folder.path}/.playlist.json');

  final Directory folder;
  final File _file;

  /// The last use of each file. Every use waits for the one before, because
  /// downloads that stop together would damage the file.
  static final Map<String, Future<void>> _lastUses = {};

  Future<T> _inTurn<T>(Future<T> Function() use) {
    final previous = _lastUses[_file.path] ?? Future<void>.value();
    final result = previous.then((_) => use());
    _lastUses[_file.path] = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// Returns null when the folder has no such file.
  Future<Map<String, dynamic>?> read() => _inTurn(_read);

  Future<Map<String, dynamic>?> _read() async {
    if (!await _file.exists()) return null;
    return jsonDecode(await _file.readAsString()) as Map<String, dynamic>;
  }

  Future<void> create({
    required String playlistId,
    required String playlistTitle,
    required List<Map<String, dynamic>> items,
  }) => _inTurn(() async {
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
  });

  /// Lets [change] edit the list of audios. It returns whether to save it.
  /// Does nothing when the folder has no such file.
  Future<void> update(bool Function(List<Map<String, dynamic>> items) change) =>
      _inTurn(() async {
        final data = await _read();
        if (data == null) return;

        final items =
            (data['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
        if (change(items)) {
          await _write({...data, 'items': items, 'updatedAt': _now});
        }
      });

  String get _now => DateTime.now().toIso8601String();

  /// Writes another file first, so that closing the app in the middle does not
  /// damage this one.
  Future<void> _write(Map<String, dynamic> data) async {
    final next = File('${_file.path}.new');
    await next.writeAsString(jsonEncode(data));
    await next.rename(_file.path);
  }
}
