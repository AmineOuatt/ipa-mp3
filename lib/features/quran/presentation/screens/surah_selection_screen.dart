import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/file_names.dart';
import '../../../../models/models.dart';
import '../../../../services/audio_handler.dart';
import '../../../../services/download_service.dart';
import '../../../../shared/widgets/custom_audio_notification_bar.dart';
import '../../../downloads/presentation/widgets/download_folder_dialog.dart';
import '../../../downloads/presentation/widgets/download_message.dart';
import '../../../downloads/presentation/widgets/download_queue_sheet.dart';
import '../recorded_suwar.dart';
import '../widgets/quran_search_box.dart';
import '../widgets/surah_tile.dart';

/// The suwar of one reciter. Closes with the audio that the user chooses.
class SurahSelectionScreen extends StatefulWidget {
  final String reciterName;
  final dynamic moshaf;
  final List<dynamic> suwarList;
  final String? initialSurahName;
  final String? initialSurahId;

  const SurahSelectionScreen({
    super.key,
    required this.reciterName,
    required this.moshaf,
    required this.suwarList,
    this.initialSurahName,
    this.initialSurahId,
  });

  @override
  State<SurahSelectionScreen> createState() => _SurahSelectionScreenState();
}

class _SurahSelectionScreenState extends State<SurahSelectionScreen> {
  final AudioPlayer _player = appPlayer;
  final DownloadService _downloadService = DownloadService.instance;

  late String _searchQuery = widget.initialSurahName?.trim() ?? '';
  late String? _expandedSurahId = widget.initialSurahId?.trim();
  bool _isPlayingPreview = false;
  String? _documentsPath;

  late final StreamSubscription _playerStateSubscription;
  late final StreamSubscription _downloadSubscription;

  late final List<dynamic> _suwar = recordedSuwar(
    widget.moshaf,
    widget.suwarList,
  );

  Reading? get _reading => Reading.fromRiwaya('${widget.moshaf['name']}');

  @override
  void initState() {
    super.initState();
    _findDocuments();
    _playerStateSubscription = _player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() {
        _isPlayingPreview =
            state.playing && state.processingState != ProcessingState.completed;
      });
    });
    _downloadSubscription = _downloadService.tasksStream.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _playerStateSubscription.cancel();
    _downloadSubscription.cancel();
    super.dispose();
  }

  Future<void> _findDocuments() async {
    final documents = await getApplicationDocumentsDirectory();
    if (mounted) setState(() => _documentsPath = documents.path);
  }

  String _titleOf(dynamic surah) => '${widget.reciterName} - ${surah['name']}';

  /// The file of a surah that is on the phone, in any place where this version
  /// of the app or an older one may have saved it.
  File? _findFile(dynamic surah, String url) {
    final documents = _documentsPath;
    if (documents == null) return null;

    final oldName = '${widget.reciterName}_${surah['name']}.mp3'.replaceAll(
      RegExp(r'[\\/:*?"<>|]'),
      '',
    );
    final folder = sanitizeFilename(widget.reciterName);
    final title = sanitizeFilename(_titleOf(surah));
    return [
      File(
        '$documents/audios/$folder/${recitationFilename(_titleOf(surah), url)}.mp3',
      ),
      File('$documents/$oldName'),
      File('$documents/audios/$folder/$title.mp3'),
      File('$documents/audios/$title.mp3'),
    ].where((file) => file.existsSync()).firstOrNull;
  }

  void _toggleSurah(String id) {
    setState(() {
      if (_isPlayingPreview) {
        _player.pause();
        _isPlayingPreview = false;
      }
      _expandedSurahId = _expandedSurahId == id ? null : id;
    });
  }

  Future<void> _togglePreview(String pathOrUrl) async {
    try {
      if (_player.playing) {
        await _player.pause();
        return;
      }
      if (pathOrUrl.startsWith('http')) {
        await _player.setUrl(pathOrUrl);
      } else {
        await _player.setFilePath(pathOrUrl);
      }
      await _player.play();
    } catch (e) {
      if (mounted) setState(() => _isPlayingPreview = false);
    }
  }

  void _useAudio(dynamic surah, String pathOrUrl) {
    Navigator.pop(
      context,
      SavedAudioEntry(
        path: pathOrUrl,
        name: _titleOf(surah),
        sourceReciterName: widget.reciterName,
        sourceSurahName: surah['name']?.toString(),
        sourceSurahId: surah['id']?.toString(),
        sourceReading: _reading,
      ),
    );
  }

  void _deleteFile(File file) {
    try {
      file.deleteSync();
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Deleted Successfully'),
          backgroundColor: Colors.redAccent,
        ),
      );
    } catch (_) {}
  }

  Future<void> _downloadSurah(dynamic surah, String url) async {
    await _downloadService.enqueueSingleSurahDownload(
      reciterName: widget.reciterName,
      surah: surah,
      audioUrl: url,
      reading: _reading,
    );
    if (!mounted) return;
    showDownloadMessage(
      ScaffoldMessenger.of(context),
      'Added to download queue: ${surah['name']}',
      navigator: Navigator.of(context),
    );
  }

  void _downloadAll() {
    downloadAsFolder(
      context,
      title: 'Download Full Folder of Suwar',
      text:
          'Download all ${_suwar.length} suwar of reciter "${widget.reciterName}" as a folder into your library.',
      label: 'Folder Name',
      initialName: widget.reciterName,
      confirmButton: (onPressed) => ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.black,
        ),
        onPressed: onPressed,
        child: const Text('DOWNLOAD ALL'),
      ),
      start: (folder) => _downloadService.enqueueQuranReciterDownload(
        reciterName: widget.reciterName,
        serverUrl: widget.moshaf['server'],
        suwarToDownload: _suwar,
        customFolderName: folder,
        reading: _reading,
      ),
      message: (count, folder) => 'Queued $count suwar in folder "$folder"',
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchQuery.toLowerCase();
    final matches = _suwar
        .where((s) => s['name'].toString().toLowerCase().contains(query))
        .toList();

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
      body: Container(
        color: AppColors.background,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: QuranSearchBox(
                hint: 'Search surah...',
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: matches.length,
                padding: const EdgeInsets.only(bottom: 20),
                itemBuilder: (_, index) => _buildSurah(matches[index]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSurah(dynamic surah) {
    final id = surah['id'].toString();
    final url = '${widget.moshaf['server']}${id.padLeft(3, '0')}.mp3';
    final file = _findFile(surah, url);
    final pathOrUrl = file?.path ?? url;

    return SurahTile(
      surah: surah,
      player: _player,
      isExpanded: _expandedSurahId == id,
      isPlaying: _isPlayingPreview,
      isDownloaded: file != null,
      download:
          _downloadService.findTaskOf(url) ??
          _downloadService.findTask(
            DownloadService.surahTaskId(widget.reciterName, id),
          ),
      onTap: () => _toggleSurah(id),
      onPreview: () => _togglePreview(pathOrUrl),
      onUse: () => _useAudio(surah, pathOrUrl),
      onDownload: () => _downloadSurah(surah, url),
      onDelete: () {
        if (file != null) _deleteFile(file);
      },
    );
  }
}
