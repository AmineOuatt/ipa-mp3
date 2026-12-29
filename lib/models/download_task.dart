import 'reading.dart';

enum DownloadStatus { pending, downloading, completed, failed, stopped }

class DownloadTask {
  final String id;
  final String url;
  final String title;
  final String author;
  final String? targetGroupId;
  final String? groupName;
  final int? playlistIndex;
  final String? customFilename;

  /// The reading of the reciter, for a surah.
  final Reading? reading;

  /// The files that may already be this audio. One of them is used if it is as
  /// long as the audio on the internet.
  final List<String> sameFiles;

  DownloadStatus status;
  double progress; // 0.0 to 1.0
  int downloadedBytes;
  int totalBytes;
  String? savedFilePath;
  String? error;

  DownloadTask({
    required this.id,
    required this.url,
    required this.title,
    required this.author,
    this.targetGroupId,
    this.groupName,
    this.playlistIndex,
    this.customFilename,
    this.reading,
    this.sameFiles = const [],
    this.status = DownloadStatus.pending,
    this.progress = 0.0,
    this.downloadedBytes = 0,
    this.totalBytes = 0,
  });

  bool get isActive =>
      status == DownloadStatus.pending || status == DownloadStatus.downloading;
  bool get isCompleted => status == DownloadStatus.completed;
  bool get isFailed => status == DownloadStatus.failed;
  bool get isStopped => status == DownloadStatus.stopped;
}
