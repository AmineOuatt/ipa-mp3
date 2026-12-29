import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/models.dart';
import '../../../../services/audio_library.dart';
import '../../../../services/download_service.dart';
import '../../../../shared/widgets/search_box.dart';
import 'library_tiles.dart';

/// The sheet with the saved audios and their groups.
class LibraryPanel extends StatefulWidget {
  final AudioLibrary library;
  final ValueChanged<SavedAudioEntry> onSelectAudio;
  final ValueChanged<SavedAudioEntry> onDownloadAudio;
  final ValueChanged<SavedAudioEntry> onOpenAudioSource;
  final ValueChanged<SavedAudioEntry> onMoveAudio;
  final ValueChanged<SavedAudioEntry> onRenameAudio;
  final ValueChanged<SavedAudioEntry> onDeleteAudio;
  final VoidCallback onCreateGroup;
  final ValueChanged<AudioGroup> onToggleGroup;
  final ValueChanged<AudioGroup> onAddAudiosToGroup;
  final ValueChanged<AudioGroup> onRenameGroup;
  final ValueChanged<AudioGroup> onDeleteGroup;

  const LibraryPanel({
    super.key,
    required this.library,
    required this.onSelectAudio,
    required this.onDownloadAudio,
    required this.onOpenAudioSource,
    required this.onMoveAudio,
    required this.onRenameAudio,
    required this.onDeleteAudio,
    required this.onCreateGroup,
    required this.onToggleGroup,
    required this.onAddAudiosToGroup,
    required this.onRenameGroup,
    required this.onDeleteGroup,
  });

  @override
  State<LibraryPanel> createState() => _LibraryPanelState();
}

class _LibraryPanelState extends State<LibraryPanel> {
  static const _defaultSize = 0.72;

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();
  String _searchQuery = '';

  late int _downloadedCount = _countDownloaded(DownloadService.instance.tasks);
  late final StreamSubscription<List<DownloadTask>> _downloads;

  bool get _isFullScreen =>
      _sheetController.isAttached && _sheetController.size > 0.8;

  static int _countDownloaded(List<DownloadTask> tasks) =>
      tasks.where((task) => task.isCompleted).length;

  @override
  void initState() {
    super.initState();
    // The library changes when a download is done.
    _downloads = DownloadService.instance.tasksStream.listen((tasks) {
      final count = _countDownloaded(tasks);
      if (count != _downloadedCount) setState(() => _downloadedCount = count);
    });
  }

  @override
  void dispose() {
    _downloads.cancel();
    _sheetController.dispose();
    super.dispose();
  }

  void _resizeTo(double size, {required int milliseconds}) {
    _sheetController.animateTo(
      size,
      duration: Duration(milliseconds: milliseconds),
      curve: Curves.easeOut,
    );
  }

  void _toggleFullScreen() {
    if (!_sheetController.isAttached) return;
    _resizeTo(_isFullScreen ? _defaultSize : 1.0, milliseconds: 300);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_isFullScreen) {
          _resizeTo(_defaultSize, milliseconds: 250);
        } else {
          Navigator.of(context).pop();
        }
      },
      child: DraggableScrollableSheet(
        controller: _sheetController,
        initialChildSize: _defaultSize,
        minChildSize: 0.35,
        maxChildSize: 1.0,
        snap: true,
        snapSizes: const [0.35, _defaultSize, 1.0],
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _buildHandle(),
                  _buildHeader(),
                  Expanded(child: _buildList(scrollController)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHandle() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggleFullScreen,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        width: double.infinity,
        alignment: Alignment.center,
        child: Container(
          width: 44,
          height: 5,
          decoration: BoxDecoration(
            color: Colors.grey[600],
            borderRadius: BorderRadius.circular(2.5),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Audio Library',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.add_circle,
                  color: AppColors.primary,
                  size: 24,
                ),
                onPressed: widget.onCreateGroup,
              ),
              SearchBox(
                width: 120,
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildList(ScrollController scrollController) {
    final query = _searchQuery.trim();
    return query.isEmpty
        ? _buildLibrary(scrollController)
        : _buildResults(scrollController, widget.library.search(query));
  }

  /// The audios that were found, without the groups they are in.
  Widget _buildResults(
    ScrollController scrollController,
    List<SavedAudioEntry> audios,
  ) {
    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.only(bottom: 120),
      itemCount: audios.isEmpty ? 1 : audios.length,
      itemBuilder: (context, index) => audios.isEmpty
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No audios found',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            )
          : _buildAudio(audios[index]),
    );
  }

  /// The audios without a group come first, then the groups.
  Widget _buildLibrary(ScrollController scrollController) {
    final groups = widget.library.groups;
    final ungrouped = widget.library.audiosIn(null);
    final firstGroup = ungrouped.isEmpty ? 0 : 1;

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.only(bottom: 120),
      itemCount: groups.length + firstGroup,
      itemBuilder: (context, index) => index < firstGroup
          ? Column(children: ungrouped.map(_buildAudio).toList())
          : _buildGroup(groups[index - firstGroup]),
    );
  }

  Widget _buildGroup(AudioGroup group) {
    final audios = widget.library.audiosIn(group.id);
    return Column(
      children: [
        GroupTile(
          group: group,
          audioCount: audios.length,
          onTap: () => widget.onToggleGroup(group),
          onAddAudios: () => widget.onAddAudiosToGroup(group),
          onRename: () => widget.onRenameGroup(group),
          onDelete: () => widget.onDeleteGroup(group),
        ),
        if (group.isExpanded)
          for (final audio in audios) _buildAudio(audio, isInGroup: true),
      ],
    );
  }

  Widget _buildAudio(SavedAudioEntry audio, {bool isInGroup = false}) {
    return AudioTile(
      audio: audio,
      isInGroup: isInGroup,
      onTap: () => widget.onSelectAudio(audio),
      onDownload: () => widget.onDownloadAudio(audio),
      onOpenSource: () => widget.onOpenAudioSource(audio),
      onMove: () => widget.onMoveAudio(audio),
      onRename: () => widget.onRenameAudio(audio),
      onDelete: () => widget.onDeleteAudio(audio),
    );
  }
}
