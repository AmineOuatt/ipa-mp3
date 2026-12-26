import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/models.dart';
import '../../../../services/audio_library.dart';
import '../../../../shared/widgets/name_dialog.dart';
import '../../../../shared/widgets/search_box.dart';
import 'library_dialogs.dart';
import 'library_tiles.dart';

/// The library, in a sheet that can be dragged up to the whole screen.
class LibraryPanel extends StatefulWidget {
  const LibraryPanel({
    super.key,
    required this.library,
    required this.onOpen,
    required this.onOpenSource,
    required this.onDelete,
    required this.onCreateGroup,
  });

  final AudioLibrary library;
  final ValueChanged<SavedAudioEntry> onOpen;
  final ValueChanged<SavedAudioEntry> onOpenSource;
  final ValueChanged<SavedAudioEntry> onDelete;
  final VoidCallback onCreateGroup;

  @override
  State<LibraryPanel> createState() => _LibraryPanelState();
}

class _LibraryPanelState extends State<LibraryPanel> {
  static const _smallSize = 0.35;
  static const _normalSize = 0.72;
  static const _fullSize = 1.0;

  final _sheet = DraggableScrollableController();
  String _query = '';

  AudioLibrary get _library => widget.library;
  bool get _isLarge => _sheet.isAttached && _sheet.size > 0.8;

  @override
  void dispose() {
    _sheet.dispose();
    super.dispose();
  }

  void _resize(double size, {int milliseconds = 300}) {
    _sheet.animateTo(
      size,
      duration: Duration(milliseconds: milliseconds),
      curve: Curves.easeOut,
    );
  }

  Future<void> _rename(SavedAudioEntry audio) async {
    final name = await showNameDialog(
      context,
      title: 'Edit Audio Name',
      hint: 'Enter new name',
      action: 'SAVE',
      initialName: audio.name,
    );
    if (name != null && name.isNotEmpty) _library.rename(audio, name);
  }

  Future<void> _renameGroup(AudioGroup group) async {
    final name = await showNameDialog(
      context,
      title: 'Rename Group',
      hint: 'Group name',
      action: 'RENAME',
      initialName: group.name,
    );
    if (name != null && name.isNotEmpty) _library.renameGroup(group, name);
  }

  /// The audios of a group, or those without a group, that match the search.
  List<SavedAudioEntry> _audiosIn(String? groupId) {
    return _library.audios
        .where((audio) => audio.groupId == groupId)
        .where((a) => a.name.toLowerCase().contains(_query.toLowerCase()))
        .toList()
      ..sort((a, b) => a.sortIndex.compareTo(b.sortIndex));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isLarge) {
          _resize(_normalSize, milliseconds: 250);
        } else {
          Navigator.of(context).pop();
        }
      },
      child: DraggableScrollableSheet(
        controller: _sheet,
        initialChildSize: _normalSize,
        minChildSize: _smallSize,
        maxChildSize: _fullSize,
        snap: true,
        snapSizes: const [_smallSize, _normalSize, _fullSize],
        builder: (context, scrollController) => Container(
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
                Expanded(
                  child: ListenableBuilder(
                    listenable: _library,
                    builder: (context, _) => _buildList(scrollController),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHandle() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (_sheet.isAttached) _resize(_isLarge ? _normalSize : _fullSize);
      },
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
                onChanged: (value) => setState(() => _query = value),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildList(ScrollController scrollController) {
    final sections = [null, ..._library.groups];
    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.only(bottom: 120),
      itemCount: sections.length,
      itemBuilder: (context, index) {
        final group = sections[index];
        final audios = _audiosIn(group?.id);
        return Column(
          children: [
            if (group != null)
              GroupTile(
                group: group,
                audioCount: audios.length,
                onTap: () => _library.toggleGroup(group),
                onAddAudios: () => showAudioPicker(
                  context,
                  group: group,
                  audios: _library.audios,
                  onAdded: (paths) => _library.moveToGroup(paths, group.id),
                ),
                onRename: () => _renameGroup(group),
                onDelete: () => _library.deleteGroup(group),
              ),
            if (group == null || group.isExpanded)
              for (final audio in audios)
                AudioTile(
                  audio: audio,
                  isOnPhone: _library.isOnPhone(audio),
                  inGroup: group != null,
                  onTap: () => widget.onOpen(audio),
                  onOpenSource: () => widget.onOpenSource(audio),
                  onMove: () => showGroupPicker(
                    context,
                    groups: _library.groups,
                    onSelected: (groupId) =>
                        _library.moveToGroup({audio.path}, groupId),
                  ),
                  onRename: () => _rename(audio),
                  onDelete: () => widget.onDelete(audio),
                ),
          ],
        );
      },
    );
  }
}
