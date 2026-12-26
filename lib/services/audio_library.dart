import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// The saved audios, their segments and their groups. Every change is saved on
/// the phone.
class AudioLibrary extends ChangeNotifier {
  // Changing these names would empty the library of every user.
  static const _audiosKey = 'library';
  static const _groupsKey = 'audioGroups';

  List<SavedAudioEntry> _audios = [];
  List<AudioGroup> _groups = [];

  List<SavedAudioEntry> get audios => List.unmodifiable(_audios);
  List<AudioGroup> get groups => List.unmodifiable(_groups);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _audios = _decode(prefs.getString(_audiosKey), SavedAudioEntry.fromJson);
    _groups = _decode(prefs.getString(_groupsKey), AudioGroup.fromJson);
    _sort();
    notifyListeners();
  }

  /// Reads a saved list. Entries that cannot be read are left out.
  List<T> _decode<T>(
    String? json,
    T Function(Map<String, dynamic> json) fromJson,
  ) {
    final items = <T>[];
    if (json == null || json.isEmpty) return items;
    try {
      for (final item in jsonDecode(json) as List) {
        try {
          items.add(fromJson(item as Map<String, dynamic>));
        } catch (e) {
          debugPrint('Error parsing library entry: $e');
        }
      }
    } catch (e) {
      debugPrint('Error decoding library: $e');
    }
    return items;
  }

  Future<void> _changed() async {
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _audiosKey,
      jsonEncode([for (final audio in _audios) audio.toJson()]),
    );
    await prefs.setString(
      _groupsKey,
      jsonEncode([for (final group in _groups) group.toJson()]),
    );
  }

  void _sort() {
    _audios.sort((a, b) {
      final byGroup = (a.groupId ?? '').compareTo(b.groupId ?? '');
      if (byGroup != 0) return byGroup;
      final byIndex = a.sortIndex.compareTo(b.sortIndex);
      return byIndex != 0 ? byIndex : a.name.compareTo(b.name);
    });
  }

  SavedAudioEntry? find(String path) =>
      _audios.where((audio) => audio.path == path).firstOrNull;

  /// Whether the file of [audio] is on the phone.
  bool isOnPhone(SavedAudioEntry audio) =>
      !audio.isOnline && File(audio.path).existsSync();

  /// Saves [audio] and returns the saved one. If it already was in the library,
  /// only what is known about its source is completed.
  SavedAudioEntry add(SavedAudioEntry audio) {
    final existing = find(audio.path);
    if (existing == null) {
      _audios.add(audio);
    } else {
      existing.completeSource(audio);
    }
    _changed();
    return existing ?? audio;
  }

  /// The entry that plays the surah of [audio] from the internet, if any.
  SavedAudioEntry? findOnline(SavedAudioEntry audio) {
    final reciter = (audio.sourceReciterName ?? '').trim();
    final surah = (audio.sourceSurahId ?? '').trim();
    if (reciter.isEmpty || surah.isEmpty) return null;
    return _audios
        .where(
          (other) =>
              other.isOnline &&
              (other.sourceReciterName ?? '').trim() == reciter &&
              (other.sourceSurahId ?? '').trim() == surah,
        )
        .firstOrNull;
  }

  /// Puts [audio] in the place of [old], with the segments and the group of
  /// [old]. Returns the new entry.
  SavedAudioEntry replace(SavedAudioEntry old, SavedAudioEntry audio) {
    final entry = SavedAudioEntry(
      path: audio.path,
      name: audio.name,
      segments: old.segments,
      groupId: old.groupId,
      sourceReciterName: old.sourceReciterName,
      sourceSurahName: old.sourceSurahName,
      sourceSurahId: old.sourceSurahId,
    )..completeSource(audio);
    _audios[_audios.indexOf(old)] = entry;
    _changed();
    return entry;
  }

  /// Adds an audio that has just been downloaded. If it already was in the
  /// library, it keeps its name, its segments and its group.
  void addDownloaded(SavedAudioEntry audio) {
    final existing = find(audio.path);
    if (existing == null) {
      _audios.add(audio);
    } else {
      existing.completeSource(audio);
      existing.groupId ??= audio.groupId;
      existing.playlistIndex ??= audio.playlistIndex;
    }
    _sort();
    _changed();
  }

  /// Saves the changes made to [audio].
  void update(SavedAudioEntry audio) {
    final index = _audios.indexWhere((other) => other.path == audio.path);
    if (index == -1) return;
    _audios[index] = audio;
    _changed();
  }

  void rename(SavedAudioEntry audio, String name) {
    audio.name = name;
    _changed();
  }

  void remove(SavedAudioEntry audio) {
    _audios.remove(audio);
    _changed();
  }

  /// The audio [step] places after [current] in its group, or in the whole
  /// library if it has none. After the last one comes the first one.
  SavedAudioEntry? neighbour(SavedAudioEntry? current, int step) {
    if (_audios.isEmpty) return null;
    var queue = _audios;
    if (current?.groupId != null) {
      final group = _audios.where((a) => a.groupId == current!.groupId).toList()
        ..sort((a, b) => a.sortIndex.compareTo(b.sortIndex));
      if (group.isNotEmpty) queue = group;
    }

    final index = queue.indexWhere((audio) => audio.path == current?.path);
    if (index == -1) return step > 0 ? queue.first : queue.last;
    return queue[(index + step) % queue.length];
  }

  void createGroup(String name) => addGroup(
    AudioGroup(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
    ),
  );

  void addGroup(AudioGroup group) {
    if (_groups.every((other) => other.id != group.id)) {
      _groups.add(group);
    }
    _changed();
  }

  /// Adds the group of a folder of downloads. It takes the place of the group
  /// that already has its name, if any.
  void addDownloadedGroup(AudioGroup group) {
    final index = _groups.indexWhere((other) => other.name == group.name);
    if (index != -1 && _groups.every((other) => other.id != group.id)) {
      final old = _groups[index];
      group.isExpanded = old.isExpanded;
      _groups[index] = group;
      for (final audio in _audios) {
        if (audio.groupId == old.id) audio.groupId = group.id;
      }
    }
    addGroup(group);
  }

  void renameGroup(AudioGroup group, String name) {
    group.name = name;
    _changed();
  }

  /// Deletes [group], and keeps its audios.
  void deleteGroup(AudioGroup group) {
    for (final audio in _audios) {
      if (audio.groupId == group.id) audio.groupId = null;
    }
    _groups.removeWhere((other) => other.id == group.id);
    _changed();
  }

  void toggleGroup(AudioGroup group) {
    group.isExpanded = !group.isExpanded;
    notifyListeners();
  }

  /// Moves audios to the group [groupId], or out of their group if it is null.
  void moveToGroup(Set<String> paths, String? groupId) {
    for (final audio in _audios) {
      if (paths.contains(audio.path)) audio.groupId = groupId;
    }
    _changed();
  }
}
