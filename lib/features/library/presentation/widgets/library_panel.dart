import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/models.dart';
import '../../../../services/audio_library.dart';
import '../../../../services/download_service.dart';
import '../../../../shared/widgets/search_box.dart';
import 'library_tiles.dart';

/// The saved audios and their groups, with a search box. It is shown in a sheet
/// from the bottom, and in a panel from the side.
class LibraryPanel extends StatefulWidget {
  final AudioLibrary library;

  /// The controller of the sheet. There is none in the panel from the side.
  final ScrollController? scrollController;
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
    this.scrollController,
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
  String _searchQuery = '';

  late int _downloadedCount = _countDownloaded(DownloadService.instance.tasks);
  late final StreamSubscription<List<DownloadTask>> _downloads;

  static int _countDownloaded(List<DownloadTask> tasks) =>
      tasks.where((task) => task.isCompleted).length;

  @override
  void initState() {
    super.initState();
    widget.library.addListener(_refresh);
    // The button of a download changes when it is done.
    _downloads = DownloadService.instance.tasksStream.listen((tasks) {
      final count = _countDownloaded(tasks);
      if (count != _downloadedCount) setState(() => _downloadedCount = count);
    });
  }

  @override
  void dispose() {
    widget.library.removeListener(_refresh);
    _downloads.cancel();
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        Expanded(child: _buildList()),
      ],
    );
  }

  Widget _buildHeader() {
    final isSheet = widget.scrollController != null;
    final title = Row(
      children: [
        const Expanded(
          child: Text(
            'Audio Library',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        IconButton(
          icon: const Icon(
            Icons.add_circle,
            color: AppColors.primary,
            size: 24,
          ),
          onPressed: widget.onCreateGroup,
        ),
        if (isSheet) SearchBox(width: 120, onChanged: _search),
      ],
    );
    if (isSheet) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: title,
      );
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 8, 4),
          child: title,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: SearchBox(onChanged: _search),
        ),
      ],
    );
  }

  void _search(String query) => setState(() => _searchQuery = query);

  Widget _buildList() {
    final query = _searchQuery.trim();
    return query.isEmpty
        ? _buildLibrary()
        : _buildResults(widget.library.search(query));
  }

  /// The audios that were found, without the groups they are in.
  Widget _buildResults(List<SavedAudioEntry> audios) {
    return ListView.builder(
      controller: widget.scrollController,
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
  Widget _buildLibrary() {
    final groups = widget.library.groups;
    final ungrouped = widget.library.audiosIn(null);
    final firstGroup = ungrouped.isEmpty ? 0 : 1;

    return ListView.builder(
      controller: widget.scrollController,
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
