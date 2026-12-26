import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/models.dart';

/// An audio in the library. It is smaller inside a group.
class AudioTile extends StatelessWidget {
  const AudioTile({
    super.key,
    required this.audio,
    required this.isOnPhone,
    required this.inGroup,
    required this.onTap,
    required this.onOpenSource,
    required this.onMove,
    required this.onRename,
    required this.onDelete,
  });

  final SavedAudioEntry audio;
  final bool isOnPhone;
  final bool inGroup;
  final VoidCallback onTap;
  final VoidCallback onOpenSource;
  final VoidCallback onMove;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      switch (audio) {
        _ when audio.isOnline => Icons.cloud_upload,
        _ when isOnPhone => Icons.download_done,
        _ => Icons.album,
      },
      color: audio.isOnline || isOnPhone ? AppColors.primary : Colors.grey,
      size: inGroup ? 18 : null,
    );

    return Container(
      margin: inGroup
          ? const EdgeInsets.only(left: 10, right: 12, top: 2, bottom: 2)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: inGroup
            ? Padding(padding: const EdgeInsets.only(left: 12), child: icon)
            : icon,
        title: Text(audio.name, style: const TextStyle(color: Colors.white)),
        subtitle: Text(
          '${audio.segments.length} segments',
          style: const TextStyle(color: Colors.grey),
        ),
        trailing: _ActionMenu({
          'Open source (Imam/Surah)': onOpenSource,
          'Move to group': onMove,
          'Rename': onRename,
          'Delete': onDelete,
        }),
        onTap: onTap,
      ),
    );
  }
}

/// The title of a group. Tapping it shows or hides its audios.
class GroupTile extends StatelessWidget {
  const GroupTile({
    super.key,
    required this.group,
    required this.audioCount,
    required this.onTap,
    required this.onAddAudios,
    required this.onRename,
    required this.onDelete,
  });

  final AudioGroup group;
  final int audioCount;
  final VoidCallback onTap;
  final VoidCallback onAddAudios;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(
        group.isExpanded ? Icons.folder_open : Icons.folder,
        color: AppColors.primary,
      ),
      title: Text(
        group.name,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      subtitle: Text(
        '$audioCount items',
        style: const TextStyle(color: Colors.grey),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(
              Icons.add_circle_outline,
              color: AppColors.primary,
              size: 20,
            ),
            tooltip: 'Add audio to group',
            onPressed: onAddAudios,
          ),
          _ActionMenu({'Rename group': onRename, 'Delete group': onDelete}),
        ],
      ),
      onTap: onTap,
    );
  }
}

/// A "three dots" menu, with what each choice does.
class _ActionMenu extends StatelessWidget {
  const _ActionMenu(this.actions);

  final Map<String, VoidCallback> actions;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VoidCallback>(
      icon: const Icon(Icons.more_vert, color: Colors.grey, size: 18),
      color: AppColors.menu,
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        for (final MapEntry(key: label, value: action) in actions.entries)
          PopupMenuItem(value: action, child: Text(label)),
      ],
    );
  }
}
