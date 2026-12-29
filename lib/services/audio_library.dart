import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/file_names.dart';
import '../models/models.dart';

/// The saved audios and their groups. They are kept in the phone's storage.
/// Its listeners are told of a change when it is saved.
class AudioLibrary extends ChangeNotifier {
  SharedPreferences? _prefs;

  List<SavedAudioEntry> audios = [];
  List<AudioGroup> groups = [];

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    audios = _read('library', SavedAudioEntry.fromJson);
    groups = _read('audioGroups', AudioGroup.fromJson);
    _sort();
  }

  /// Entries that are damaged are left out.
  List<T> _read<T>(String key, T Function(Map<String, dynamic>) fromJson) {
    final entries = <T>[];
    try {
      final json = _prefs?.getString(key) ?? '';
      if (json.isEmpty) return entries;
      for (final entry in jsonDecode(json) as List) {
        try {
          entries.add(fromJson(entry as Map<String, dynamic>));
        } catch (e) {
          debugPrint('Error parsing an entry of $key: $e');
        }
      }
    } catch (e) {
      debugPrint('Error decoding $key: $e');
    }
    return entries;
  }

  Future<void> save() async {
    notifyListeners();
    await _prefs?.setString(
      'library',
      jsonEncode(audios.map((e) => e.toJson()).toList()),
    );
    await _prefs?.setString(
      'audioGroups',
      jsonEncode(groups.map((g) => g.toJson()).toList()),
    );
  }

  void _sort() {
    audios.sort((a, b) {
      final byGroup = (a.groupId ?? '').compareTo(b.groupId ?? '');
      if (byGroup != 0) return byGroup;
      final byIndex = a.sortIndex.compareTo(b.sortIndex);
      return byIndex != 0 ? byIndex : a.name.compareTo(b.name);
    });
  }

  SavedAudioEntry? find(String path) =>
      audios.where((audio) => audio.path == path).firstOrNull;

  /// The entry that plays the same surah as [audio] from the internet.
  SavedAudioEntry? findOnlineVersion(SavedAudioEntry audio) {
    final reciter = audio.sourceReciterName ?? '';
    final surahId = audio.sourceSurahId ?? '';
    if (reciter.isEmpty || surahId.isEmpty) return null;

    return audios
        .where(
          (other) =>
              other.isOnline &&
              (other.sourceReciterName ?? '').trim() == reciter.trim() &&
              (other.sourceSurahId ?? '').trim() == surahId.trim(),
        )
        .firstOrNull;
  }

  /// What "next" and "previous" go through: the group of [current], or all
  /// the audios when it has none.
  List<SavedAudioEntry> queueOf(SavedAudioEntry? current) {
    final groupId = current?.groupId;
    if (groupId == null) return audios;
    final group = audiosIn(groupId);
    return group.isEmpty ? audios : group;
  }

  /// The audios of a group, or those without one.
  List<SavedAudioEntry> audiosIn(String? groupId) =>
      audios.where((audio) => audio.groupId == groupId).toList()
        ..sort((a, b) => a.sortIndex.compareTo(b.sortIndex));

  /// The audios whose name has [query], in all the groups.
  List<SavedAudioEntry> search(String query) => audios
      .where((audio) => audio.name.toLowerCase().contains(query.toLowerCase()))
      .toList();

  /// Changes the audio at [path] and saves. Returns false if it is not in the
  /// library any more.
  Future<bool> update(
    String path,
    void Function(SavedAudioEntry audio) change,
  ) async {
    final audio = find(path);
    if (audio == null) return false;
    change(audio);
    await save();
    return true;
  }

  void replace(SavedAudioEntry old, SavedAudioEntry updated) {
    audios[audios.indexOf(old)] = updated;
  }

  /// Adds an audio that was downloaded. If it is already in the library, it
  /// keeps its name, its segments and its group. This is also so for the audio
  /// that was played from [url], where the download comes from.
  void addDownloaded(SavedAudioEntry audio, [String? url]) {
    final file = find(audio.path);
    final online = url == null ? null : find(url);
    online?.moveTo(audio.path);
    if (online != null && file != null) _join(online, file);

    final saved = online ?? file;
    if (saved == null) {
      audios.add(audio);
    } else {
      saved
        ..updateSource(audio)
        ..groupId ??= audio.groupId
        ..playlistIndex ??= audio.playlistIndex;
    }
    _sort();
  }

  /// Puts [other], the same audio as [kept], into it.
  void _join(SavedAudioEntry kept, SavedAudioEntry other) {
    final ids = kept.segments.map((segment) => segment.id).toSet();
    kept
      ..segments.addAll(other.segments.where((s) => !ids.contains(s.id)))
      ..ayahs ??= other.ayahs
      ..groupId ??= other.groupId
      ..playlistIndex ??= other.playlistIndex;
    audios.removeWhere((audio) => identical(audio, other));
  }

  /// Adds the group of a download, if it is not there. It takes the place of
  /// all the groups with its name: older versions made one at every download.
  void addGroup(AudioGroup group) {
    if (groups.any((g) => g.id == group.id)) return;

    final name = sanitizeFilename(group.name);
    final old = groups.where((g) => sanitizeFilename(g.name) == name).toList();
    if (old.isEmpty) {
      groups.add(group);
      return;
    }

    group.isExpanded = old.first.isExpanded;
    groups[groups.indexOf(old.first)] = group;
    groups.removeWhere(old.contains);
    for (final audio in audios) {
      if (old.any((g) => g.id == audio.groupId)) audio.groupId = group.id;
    }
    _sort();
  }

  /// Deletes [group], but keeps its audios.
  void deleteGroup(AudioGroup group) {
    for (final audio in audios.where((a) => a.groupId == group.id)) {
      audio.groupId = null;
    }
    groups.removeWhere((g) => g.id == group.id);
  }
}
