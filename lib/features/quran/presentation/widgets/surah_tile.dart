import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/download_task.dart';

/// A surah. When it [isExpanded], it can be heard, used and downloaded.
class SurahTile extends StatelessWidget {
  final dynamic surah;
  final AudioPlayer player;
  final bool isExpanded;
  final bool isPlaying;
  final bool isDownloaded;

  /// Its place in the queue of downloads, if any.
  final DownloadTask? download;

  final VoidCallback onTap;
  final VoidCallback onPreview;
  final VoidCallback onUse;
  final VoidCallback onDownload;
  final VoidCallback onDelete;

  const SurahTile({
    super.key,
    required this.surah,
    required this.player,
    required this.isExpanded,
    required this.isPlaying,
    required this.isDownloaded,
    required this.download,
    required this.onTap,
    required this.onPreview,
    required this.onUse,
    required this.onDownload,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 4,
          ),
          leading: CircleAvatar(
            backgroundColor: Colors.transparent,
            child: Text(
              '${surah['id']}',
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
          ),
          title: Text(
            surah['name'],
            style: TextStyle(
              color: isExpanded ? AppColors.primary : Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          trailing: Icon(
            isExpanded ? Icons.keyboard_arrow_up : Icons.more_horiz,
            color: Colors.white54,
          ),
          onTap: onTap,
        ),
        if (isExpanded)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: AppColors.background,
            child: Column(
              children: [
                _buildPreview(),
                const SizedBox(height: 12),
                _buildActions(),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildPreview() {
    return Row(
      children: [
        GestureDetector(
          onTap: onPreview,
          child: Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPlaying ? Icons.pause : Icons.play_arrow,
              color: Colors.black,
              size: 28,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: _PositionSlider(player)),
      ],
    );
  }

  Widget _buildActions() {
    final task = download;
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.primary),
              ),
              foregroundColor: AppColors.primary,
            ),
            onPressed: onUse,
            child: Text(
              isDownloaded ? 'Use Audio (Offline)' : 'Use Audio (Stream)',
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (task != null && task.isActive)
          Padding(
            padding: const EdgeInsets.all(8),
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                value: task.progress > 0 ? task.progress : null,
                color: AppColors.primary,
                strokeWidth: 3,
              ),
            ),
          )
        else if (isDownloaded)
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            tooltip: 'Delete',
            onPressed: onDelete,
          )
        else
          IconButton(
            icon: const Icon(Icons.download_for_offline, color: Colors.white70),
            tooltip: 'Download',
            onPressed: onDownload,
          ),
      ],
    );
  }
}

class _PositionSlider extends StatelessWidget {
  final AudioPlayer player;

  const _PositionSlider(this.player);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: player.positionStream,
      builder: (context, position) => StreamBuilder(
        stream: player.durationStream,
        builder: (context, duration) {
          final end = duration.data?.inMilliseconds.toDouble() ?? 0;
          final now = position.data?.inMilliseconds.toDouble() ?? 0;
          return SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            ),
            child: Slider(
              value: now > end ? end : now,
              max: end == 0 ? 1 : end,
              activeColor: AppColors.primary,
              inactiveColor: Colors.white24,
              onChanged: (value) =>
                  player.seek(Duration(milliseconds: value.toInt())),
            ),
          );
        },
      ),
    );
  }
}
