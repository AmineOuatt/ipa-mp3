import '../core/utils/audio_path.dart';
import '../core/utils/file_names.dart';
import 'audio_ayahs.dart';
import 'loop_bookmark.dart';
import 'reading.dart';

class SavedAudioEntry {
  static const _lastPlace = 999999;

  /// The address or the file that is played.
  String path;
  String name;
  List<LoopBookmark> segments;
  String? groupId;
  String? sourceReciterName;
  String? sourceSurahName;
  String? sourceSurahId;
  int? playlistIndex;

  /// The reading of the reciter, if the audio is from the Quran browser.
  Reading? sourceReading;

  /// The ayahs of this audio, if it was split.
  AudioAyahs? ayahs;

  SavedAudioEntry({
    required this.path,
    required this.name,
    List<LoopBookmark>? segments,
    this.groupId,
    this.sourceReciterName,
    this.sourceSurahName,
    this.sourceSurahId,
    this.playlistIndex,
    this.sourceReading,
    this.ayahs,
  }) : segments = segments ?? [];

  bool get isOnline => isOnlinePath(path);

  /// Whether the mushaf can follow this audio.
  bool get hasMushaf => ayahs?.of(ayahs!.reading).isNotEmpty ?? false;

  /// The place in a playlist: the one it was saved with, or the number that
  /// the file name begins with. Audios without any come last.
  int get sortIndex {
    if (playlistIndex != null) return playlistIndex!;
    final number = RegExp(r'^\d+').stringMatch(filenameOf(path));
    return int.tryParse(number ?? '') ?? _lastPlace;
  }

  /// Plays from [file] from now on, and stays at its place in the lists.
  void moveTo(String file) {
    if (sortIndex != _lastPlace) playlistIndex ??= sortIndex;
    path = file;
  }

  /// Copies the reciter and surah of [other], except those it does not have.
  void updateSource(SavedAudioEntry other) {
    if (other.sourceReciterName?.isNotEmpty == true) {
      sourceReciterName = other.sourceReciterName;
    }
    if (other.sourceSurahName?.isNotEmpty == true) {
      sourceSurahName = other.sourceSurahName;
    }
    if (other.sourceSurahId?.isNotEmpty == true) {
      sourceSurahId = other.sourceSurahId;
    }
    sourceReading = other.sourceReading ?? sourceReading;
  }

  Map<String, dynamic> toJson() => {
    'path': path,
    'name': name,
    'segments': segments.map((s) => s.toJson()).toList(),
    'groupId': groupId,
    'sourceReciterName': sourceReciterName,
    'sourceSurahName': sourceSurahName,
    'sourceSurahId': sourceSurahId,
    'playlistIndex': playlistIndex,
    if (sourceReading != null) 'sourceReading': sourceReading!.name,
    if (ayahs != null) 'ayahs': ayahs!.toJson(),
  };

  factory SavedAudioEntry.fromJson(Map<String, dynamic> json) =>
      SavedAudioEntry(
        path: json['path'],
        name: json['name'],
        segments: (json['segments'] as List)
            .map((s) => LoopBookmark.fromJson(s as Map<String, dynamic>))
            .toList(),
        groupId: json['groupId'],
        sourceReciterName: json['sourceReciterName'],
        sourceSurahName: json['sourceSurahName'],
        sourceSurahId: json['sourceSurahId'],
        playlistIndex: json['playlistIndex'] is int
            ? json['playlistIndex']
            : null,
        sourceReading: Reading.fromName(json['sourceReading']),
        ayahs: AudioAyahs.fromJson(json['ayahs']),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SavedAudioEntry &&
          runtimeType == other.runtimeType &&
          path == other.path;

  @override
  int get hashCode => path.hashCode;
}
