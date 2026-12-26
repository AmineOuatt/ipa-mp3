import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart' as yt;

import '../../../../core/constants/app_colors.dart';
import '../../../../models/models.dart';
import '../../../../services/download_folder.dart';
import '../../../../services/download_service.dart';
import '../../../../shared/widgets/custom_audio_notification_bar.dart';
import '../widgets/download_controls.dart';
import '../widgets/download_folder_dialog.dart';
import '../widgets/download_task_tile.dart';
import '../widgets/youtube_previews.dart';

/// Finds a YouTube video or playlist from its link, and downloads its audio.
class YoutubeDownloadScreen extends StatefulWidget {
  const YoutubeDownloadScreen({super.key});

  @override
  State<YoutubeDownloadScreen> createState() => _YoutubeDownloadScreenState();
}

class _YoutubeDownloadScreenState extends State<YoutubeDownloadScreen> {
  final _urlController = TextEditingController();
  final _service = DownloadService.instance;

  bool _isLoading = false;
  String? _error;

  yt.Video? _video;
  ({yt.Playlist info, List<yt.Video> videos})? _playlist;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty) {
      _urlController.text = text;
      _findLink();
    }
  }

  Future<void> _findLink() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
      _video = null;
      _playlist = null;
    });

    try {
      if (url.contains('list=') || url.contains('playlist')) {
        final info = await _service.youtube.playlist(url);
        final videos = await _service.youtube.playlistVideos(url);
        if (mounted) setState(() => _playlist = (info: info, videos: videos));
      } else {
        final video = await _service.youtube.video(url);
        if (mounted) setState(() => _video = video);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not load YouTube URL. Please verify the link and internet '
              'connection.',
        );
      }
    }
    if (mounted) setState(() => _isLoading = false);
  }

  void _downloadVideo(yt.Video video) {
    _service.enqueueSingleDownload(video: video);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Downloading: ${video.title}'),
        backgroundColor: AppColors.primary,
      ),
    );
    setState(() => _video = null);
    _urlController.clear();
  }

  Future<void> _downloadPlaylist(
    yt.Playlist playlist,
    List<yt.Video> videos,
  ) async {
    final started = await downloadAsFolder(
      context,
      title: 'Download Playlist as Folder',
      text: '${videos.length} audio tracks will be downloaded.',
      label: 'Folder Name / Reciter',
      initialName: safeFilename(playlist.title),
      button: (submit) => TextButton(
        onPressed: submit,
        child: const Text(
          'START DOWNLOAD',
          style: TextStyle(color: AppColors.primary),
        ),
      ),
      start: (folder) => _service.enqueuePlaylistDownload(
        playlist: playlist,
        videos: videos,
        customFolderName: folder,
      ),
      message: (count, folder) => 'Queued $count tracks in folder "$folder"',
    );
    if (!started || !mounted) return;
    setState(() => _playlist = null);
    _urlController.clear();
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
            onPressed: _service.clearCompleted,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: _buildSearch(),
          ),
          const Divider(color: Colors.white12, height: 24),
          Expanded(
            child: StreamBuilder(
              stream: _service.tasksStream,
              initialData: _service.tasks,
              builder: (_, snapshot) => _buildQueue(snapshot.data ?? const []),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    final video = _video;
    final playlist = _playlist;
    return Column(
      children: [
        Row(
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
                onSubmitted: (_) => _findLink(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.paste_rounded, color: AppColors.primary),
              tooltip: 'Paste from clipboard',
              onPressed: _paste,
            ),
            IconButton(
              icon: const Icon(Icons.search, color: Colors.white),
              tooltip: 'Analyze URL',
              onPressed: _findLink,
            ),
          ],
        ),
        if (_isLoading) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(color: AppColors.primary),
        ],
        if (_error case final error?) ...[
          const SizedBox(height: 12),
          _buildError(error),
        ],
        if (video != null) ...[
          const SizedBox(height: 12),
          VideoPreview(video, onDownload: () => _downloadVideo(video)),
        ],
        if (playlist != null) ...[
          const SizedBox(height: 12),
          PlaylistPreview(
            playlist.info,
            videoCount: playlist.videos.length,
            onDownload: () => _downloadPlaylist(playlist.info, playlist.videos),
          ),
        ],
      ],
    );
  }

  Widget _buildError(String error) {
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
              error,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQueue(List<DownloadTask> tasks) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Text(
                'Download Queue',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Expanded(child: DownloadControls(tasks)),
            ],
          ),
        ),
        Expanded(
          child: tasks.isEmpty
              ? const Center(
                  child: Text(
                    'No downloads in queue.\n'
                    'Paste a YouTube URL above to begin.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  itemCount: tasks.length,
                  itemBuilder: (_, index) => DownloadTaskTile(tasks[index]),
                ),
        ),
      ],
    );
  }
}
