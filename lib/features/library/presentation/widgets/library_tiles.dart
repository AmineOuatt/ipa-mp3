import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/models.dart';
import 'download_button.dart';

/// An audio in the library. It is smaller inside a group.
class AudioTile extends StatelessWidget {
  final SavedAudioEntry audio;
  final bool isInGroup;
  final VoidCallback onTap;
  final VoidCallback onDownload;
  final VoidCallback onOpenSource;
  final VoidCallback onMove;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const AudioTile({
    super.key,
    required this.audio,
    required this.isInGroup,
    required this.onTap,
    required this.onDownload,
    required this.onOpenSource,
    required this.onMove,
    required this.onRename,
    required this.onDelete,
  });

  bool get _isDownloaded {
    try {
      return File(audio.path).existsSync();
    } catch (e) {
      debugPrint('Error checking file: $e');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final (iconData, iconColor) = switch (audio) {
      _ when audio.isOnline => (Icons.cloud_upload, AppColors.primary),
      _ when _isDownloaded => (Icons.download_done, AppColors.primary),
      _ => (Icons.album, Colors.grey),
    };
    final icon = Icon(iconData, color: iconColor, size: isInGroup ? 18 : null);

    return Container(
      margin: isInGroup
          ? const EdgeInsets.only(left: 10, right: 12, top: 2, bottom: 2)
          : const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: isInGroup
            ? Padding(padding: const EdgeInsets.only(left: 12), child: icon)
            : icon,
        title: Text(audio.name, style: const TextStyle(color: Colors.white)),
        subtitle: Text(
          '${audio.segments.length} segments',
          style: const TextStyle(color: Colors.grey),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (audio.isOnline)
              DownloadButton(audio: audio, onDownload: onDownload),
            _ActionMenu({
              'Open source (Imam/Surah)': onOpenSource,
              'Move to group': onMove,
              'Rename': onRename,
              'Delete': onDelete,
            }),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

/// The title of a group. Tapping it shows or hides its audios.
class GroupTile extends StatelessWidget {
  final AudioGroup group;
  final int audioCount;
  final VoidCallback onTap;
  final VoidCallback onAddAudios;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const GroupTile({
    super.key,
    required this.group,
    required this.audioCount,
    required this.onTap,
    required this.onAddAudios,
    required this.onRename,
    required this.onDelete,
  });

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
  final Map<String, VoidCallback> actions;

  const _ActionMenu(this.actions);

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
