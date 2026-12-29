import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart' show Video;

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/file_names.dart';
import '../../../../services/download_service.dart';
import '../../../../services/youtube_link.dart';
import '../../../../services/youtube_playlist.dart';
import '../../../../shared/widgets/custom_audio_notification_bar.dart';
import '../widgets/download_controls.dart';
import '../widgets/download_folder_dialog.dart';
import '../widgets/download_message.dart';
import '../widgets/download_task_tile.dart';
import '../widgets/downloads_builder.dart';
import '../widgets/youtube_previews.dart';

/// Finds a video or a playlist from its link, and shows all the downloads.
class YoutubeDownloadScreen extends StatefulWidget {
  const YoutubeDownloadScreen({super.key});

  @override
  State<YoutubeDownloadScreen> createState() => _YoutubeDownloadScreenState();
}

class _YoutubeDownloadScreenState extends State<YoutubeDownloadScreen> {
  final TextEditingController _urlController = TextEditingController();
  final DownloadService _downloadService = DownloadService.instance;

  bool _isLoading = false;
  String? _errorMessage;

  // What was found: a video or a playlist.
  Video? _video;
  YoutubePlaylist? _playlist;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty) {
      _urlController.text = text;
      _analyzeUrl();
    }
  }

  Future<void> _analyzeUrl() async {
    final text = _urlController.text.trim();
    if (text.isEmpty) return;

    final link = YoutubeLink.find(text);
    setState(() {
      _isLoading = link != null;
      _errorMessage = link == null ? 'This is not a YouTube link.' : null;
      _video = null;
      _playlist = null;
    });
    if (link == null) return;

    try {
      final playlist = await _findPlaylist(link);
      final video = playlist == null
          ? await _downloadService.youtube.fetchVideo(link.videoId!)
          : null;
      if (!mounted) return;
      setState(() {
        _playlist = playlist;
        _video = video;
      });
    } catch (e) {
      debugPrint('Error loading $text: $e');
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Could not load YouTube URL. Please verify the link and internet connection.';
      });
    }
    setState(() => _isLoading = false);
  }

  /// The playlist of [link]. Null if only its video can be downloaded: YouTube
  /// does not show the videos of a mix or of a private playlist.
  Future<YoutubePlaylist?> _findPlaylist(YoutubeLink link) async {
    final id = link.playlistId;
    if (id == null) return null;
    try {
      return await _downloadService.youtube.fetchPlaylist(id);
    } catch (_) {
      if (link.videoId == null) rethrow;
      return null;
    }
  }

  void _downloadVideo(Video video) {
    _downloadService.enqueueSingleDownload(video: video);
    showDownloadMessage(
      ScaffoldMessenger.of(context),
      'Downloading: ${video.title}',
    );
    setState(() {
      _video = null;
      _urlController.clear();
    });
  }

  Future<void> _downloadPlaylist(YoutubePlaylist playlist) async {
    final hasStarted = await downloadAsFolder(
      context,
      title: 'Download Playlist as Folder',
      text: '${playlist.videos.length} audio tracks will be downloaded.',
      label: 'Folder Name / Reciter',
      initialName: sanitizeFilename(playlist.title),
      confirmButton: (onPressed) => TextButton(
        onPressed: onPressed,
        child: const Text(
          'START DOWNLOAD',
          style: TextStyle(color: AppColors.primary),
        ),
      ),
      start: (folder) => _downloadService.enqueuePlaylistDownload(
        playlist: playlist,
        customFolderName: folder,
      ),
      message: (count, folder) => 'Queued $count tracks in folder "$folder"',
    );
    if (!hasStarted || !mounted) return;
    setState(() {
      _playlist = null;
      _urlController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: const CustomAudioNotificationBar(),
      appBar: AppBar(
        title: const Text('YouTube Audio Downloader'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Clear completed',
            icon: const Icon(Icons.cleaning_services_outlined),
            onPressed: _downloadService.clearCompleted,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(children: [_buildUrlField(), ..._buildResult()]),
          ),
          const Divider(color: Colors.white12, height: 24),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  'Download Queue',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Spacer(),
                DownloadControls(),
              ],
            ),
          ),
          Expanded(child: _buildQueue()),
        ],
      ),
    );
  }

  Widget _buildUrlField() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _urlController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Paste YouTube video or playlist link...',
              hintStyle: const TextStyle(color: Colors.grey),
              filled: true,
              fillColor: AppColors.surface,
              prefixIcon: const Icon(Icons.link, color: Colors.grey),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
            onSubmitted: (_) => _analyzeUrl(),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.paste_rounded, color: AppColors.primary),
          tooltip: 'Paste from clipboard',
          onPressed: _pasteFromClipboard,
        ),
        IconButton(
          icon: const Icon(Icons.search, color: Colors.white),
          tooltip: 'Analyze URL',
          onPressed: _analyzeUrl,
        ),
      ],
    );
  }

  /// What is shown under the link: its progress, an error or what was found.
  List<Widget> _buildResult() {
    final error = _errorMessage;
    final video = _video;
    final playlist = _playlist;

    return [
      if (_isLoading) ...const [
        SizedBox(height: 16),
        LinearProgressIndicator(color: AppColors.primary),
      ],
      if (error != null) ...[const SizedBox(height: 12), _buildError(error)],
      if (video != null) ...[
        const SizedBox(height: 12),
        VideoPreview(video, onDownload: () => _downloadVideo(video)),
      ],
      if (playlist != null) ...[
        const SizedBox(height: 12),
        PlaylistPreview(
          playlist,
          onDownload: () => _downloadPlaylist(playlist),
        ),
      ],
    ];
  }

  Widget _buildError(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withAlpha(40),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.redAccent.withAlpha(80)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.redAccent, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQueue() {
    return DownloadsBuilder(
      builder: (tasks) => tasks.isEmpty
          ? const Center(
              child: Text(
                'No downloads in queue.\nPaste a YouTube URL above to begin.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              itemCount: tasks.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, index) => DownloadTaskTile(tasks[index]),
            ),
    );
  }
}
