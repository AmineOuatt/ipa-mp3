import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/audio_path.dart';
import '../../../../models/models.dart';
import '../../../../services/audio_handler.dart';
import '../../../../services/download_service.dart';
import '../../../../services/loop_player.dart';
import '../../../../services/quran_api.dart';
import '../../../../shared/widgets/custom_audio_notification_bar.dart';
import '../../../downloads/presentation/widgets/download_folder_dialog.dart';
import '../../../downloads/presentation/widgets/download_queue_sheet.dart';
import '../../../downloads/presentation/widgets/queued_message.dart';
import '../widgets/quran_search_box.dart';
import '../widgets/surah_tile.dart';

/// Lists the surahs of a reciter. Returns the one that the user chooses.
class SurahSelectionScreen extends StatefulWidget {
  const SurahSelectionScreen({
    super.key,
    required this.reciterName,
    required this.recordings,
    required this.suwar,
    this.initialSurahName,
    this.initialSurahId,
  });

  final String reciterName;
  final dynamic recordings;
  final List<dynamic> suwar;
  final String? initialSurahName;
  final String? initialSurahId;

  @override
  State<SurahSelectionScreen> createState() => _SurahSelectionScreenState();
}

class _SurahSelectionScreenState extends State<SurahSelectionScreen> {
  final AudioPlayer _player = appPlayer;
  final _downloads = DownloadService.instance;

  late String _query = widget.initialSurahName?.trim() ?? '';
  late String? _expandedId = widget.initialSurahId?.trim();
  String? _documents;
  bool _isPlaying = false;

  /// The address of the surah that the user is trying out, if any.
  Uri? _tried;

  late final StreamSubscription<PlayerState> _playerSubscription;
  late final StreamSubscription<void> _downloadsSubscription;

  @override
  void initState() {
    super.initState();
    _playerSubscription = _player.playerStateStream.listen((state) {
      setState(
        () => _isPlaying =
            state.playing && state.processingState != ProcessingState.completed,
      );
    });
    _downloadsSubscription = _downloads.tasksStream.listen(
      (_) => setState(() {}),
    );
    _findDocuments();
  }

  Future<void> _findDocuments() async {
    final folder = await getApplicationDocumentsDirectory();
    if (mounted) setState(() => _documents = folder.path);
  }

  @override
  void dispose() {
    _playerSubscription.cancel();
    _downloadsSubscription.cancel();
    if (_tried != null && addressOf(_player) == _tried) _player.pause();
    super.dispose();
  }

  File? _fileOf(dynamic surah) {
    final documents = _documents;
    return documents == null
        ? null
        : downloadedSurah(documents, widget.reciterName, surah);
  }

  void _toggleExpanded(String id) {
    if (_isPlaying) _player.pause();
    setState(() {
      _isPlaying = false;
      _expandedId = _expandedId == id ? null : id;
    });
  }

  Future<void> _preview(String pathOrUrl) async {
    try {
      if (_player.playing) {
        await _player.pause();
        return;
      }
      final address = _tried = audioUri(pathOrUrl);
      await _player.setAudioSource(AudioSource.uri(address));
      await _player.play();
    } catch (_) {
      if (mounted) setState(() => _isPlaying = false);
    }
  }

  void _use(dynamic surah, String path) {
    _tried = null;
    Navigator.pop(
      context,
      SavedAudioEntry(
        path: path,
        name: '${widget.reciterName} - ${surah['name']}',
        sourceReciterName: widget.reciterName,
        sourceSurahName: '${surah['name']}',
        sourceSurahId: '${surah['id']}',
      ),
    );
  }

  void _delete(File file) {
    try {
      file.deleteSync();
    } catch (_) {
      return;
    }
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Deleted Successfully'),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  void _download(dynamic surah) {
    _downloads.enqueueSingleSurahDownload(
      reciterName: widget.reciterName,
      surah: surah,
      audioUrl: surahUrl(widget.recordings, surah),
    );
    showQueuedMessage(
      ScaffoldMessenger.of(context),
      Navigator.of(context),
      'Added to download queue: ${surah['name']}',
      duration: const Duration(seconds: 3),
    );
  }

  void _downloadAll() {
    downloadAsFolder(
      context,
      title: 'Download Full Folder of Suwar',
      text:
          'Download all ${widget.suwar.length} suwar of reciter '
          '"${widget.reciterName}" as a folder into your library.',
      label: 'Folder Name',
      initialName: widget.reciterName,
      button: (submit) => ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.black,
        ),
        onPressed: submit,
        child: const Text('DOWNLOAD ALL'),
      ),
      start: (folder) => _downloads.enqueueQuranReciterDownload(
        reciterName: widget.reciterName,
        serverUrl: widget.recordings['server'],
        suwarToDownload: widget.suwar,
        customFolderName: folder,
      ),
      message: (count, folder) => 'Queued $count suwar in folder "$folder"',
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.toLowerCase();
    final suwar = [
      for (final surah in widget.suwar)
        if ('${surah['name']}'.toLowerCase().contains(query)) surah,
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: const CustomAudioNotificationBar(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          widget.reciterName,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded, color: Colors.white70),
            tooltip: 'View Download Queue',
            onPressed: () => showDownloadQueue(context),
          ),
          IconButton(
            icon: const Icon(
              Icons.download_for_offline_rounded,
              color: AppColors.primary,
              size: 26,
            ),
            tooltip: 'Download Full Folder of Suwar',
            onPressed: _downloadAll,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: QuranSearchBox(
              hint: 'Search surah...',
              onChanged: (query) => setState(() => _query = query),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: suwar.length,
              padding: const EdgeInsets.only(bottom: 20),
              itemBuilder: (context, index) => _buildSurah(suwar[index]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSurah(dynamic surah) {
    final id = '${surah['id']}';
    final file = _fileOf(surah);
    final path = file?.path ?? surahUrl(widget.recordings, surah);
    return SurahTile(
      surah: surah,
      player: _player,
      isExpanded: _expandedId == id,
      isPlaying: _isPlaying,
      isDownloaded: file != null,
      download: _downloads.tasks
          .where((task) => task.id == 'quran_${widget.reciterName}_$id')
          .firstOrNull,
      onTap: () => _toggleExpanded(id),
      onPreview: () => _preview(path),
      onUse: () => _use(surah, path),
      onDownload: () => _download(surah),
      onDelete: () => _delete(file!),
    );
  }
}
