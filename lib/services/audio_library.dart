import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// The saved audios and their groups. They are kept in the phone's storage.
class AudioLibrary {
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

  /// The audios of a group, or those without one, whose name has [query].
  List<SavedAudioEntry> audiosIn(String? groupId, {String query = ''}) =>
      audios
          .where(
            (audio) =>
                audio.groupId == groupId &&
                audio.name.toLowerCase().contains(query.toLowerCase()),
          )
          .toList()
        ..sort((a, b) => a.sortIndex.compareTo(b.sortIndex));

  void replace(SavedAudioEntry old, SavedAudioEntry updated) {
    audios[audios.indexOf(old)] = updated;
  }

  /// Adds [audio], or puts it in the place of the one with the same path.
  void addDownloaded(SavedAudioEntry audio) {
    final index = audios.indexOf(audio);
    if (index == -1) {
      audios.add(audio);
    } else {
      audios[index] = audio;
    }
    _sort();
  }

  void addGroup(AudioGroup group) {
    if (!groups.any((g) => g.id == group.id)) groups.add(group);
  }

  /// Deletes [group], but keeps its audios.
  void deleteGroup(AudioGroup group) {
    for (final audio in audios.where((a) => a.groupId == group.id)) {
      audio.groupId = null;
    }
    groups.removeWhere((g) => g.id == group.id);
  }
}
