import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/file_size_formatter.dart';
import '../../../../models/download_task.dart';
import '../../../../services/download_service.dart';

/// One download, with its progress and its buttons.
class DownloadTaskTile extends StatelessWidget {
  const DownloadTaskTile(this.task, {super.key, this.inSheet = false});

  final DownloadTask task;

  /// The sheet is darker than the page, so there the tile has a border.
  final bool inSheet;

  @override
  Widget build(BuildContext context) {
    final showProgress =
        task.status == DownloadStatus.downloading ||
        (task.isStopped && task.downloadedBytes > 0);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: inSheet ? AppColors.card : AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: inSheet
            ? Border.all(
                color: task.isActive
                    ? AppColors.primary.withAlpha(80)
                    : Colors.white10,
              )
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StatusIcon(task.status),
              const SizedBox(width: 10),
              Expanded(child: _buildName()),
              ..._buildButtons(),
            ],
          ),
          if (showProgress)
            ..._buildProgress()
          else if (task.isFailed) ...[
            const SizedBox(height: 4),
            Text(
              task.error ?? 'Download failed',
              style: const TextStyle(color: Colors.redAccent, fontSize: 11),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildName() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          task.title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (task.groupName != null)
          Text(
            'Folder: ${task.groupName}',
            style: const TextStyle(color: Colors.grey, fontSize: 11),
            maxLines: inSheet ? 1 : null,
            overflow: inSheet ? TextOverflow.ellipsis : null,
          ),
      ],
    );
  }

  List<Widget> _buildButtons() {
    final service = DownloadService.instance;
    void resume() => service.resumeTask(task.id);

    return [
      if (task.isActive)
        IconButton(
          icon: const Icon(
            Icons.stop_circle_outlined,
            color: Colors.orangeAccent,
            size: 20,
          ),
          tooltip: 'Stop',
          onPressed: () => service.stopTask(task.id),
        ),
      if (task.isStopped)
        IconButton(
          icon: const Icon(
            Icons.play_circle_outline,
            color: AppColors.primary,
            size: 20,
          ),
          tooltip: 'Resume',
          onPressed: resume,
        ),
      if (task.isFailed)
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.orangeAccent, size: 20),
          tooltip: 'Retry',
          onPressed: resume,
        ),
      if (!task.isActive)
        IconButton(
          icon: task.isCompleted
              ? const Icon(Icons.close, color: Colors.grey, size: 18)
              : const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                  size: 20,
                ),
          tooltip: 'Remove',
          onPressed: () => service.removeTask(task.id),
        ),
    ];
  }

  List<Widget> _buildProgress() {
    final percent = '${(task.progress * 100).toStringAsFixed(1)}%';
    final received = formatFileSize(task.downloadedBytes, exact: inSheet);
    final total = formatFileSize(task.totalBytes, exact: inSheet);

    return [
      const SizedBox(height: 8),
      LinearProgressIndicator(
        value: task.progress > 0 ? task.progress : null,
        backgroundColor: Colors.white12,
        color: task.isStopped ? Colors.orangeAccent : AppColors.primary,
      ),
      const SizedBox(height: 4),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            task.isStopped ? 'Stopped ($percent)' : percent,
            style: TextStyle(
              color: task.isStopped ? Colors.orangeAccent : Colors.grey,
              fontSize: 11,
            ),
          ),
          Text(
            '$received / $total',
            style: const TextStyle(color: Colors.grey, fontSize: 11),
          ),
        ],
      ),
    ];
  }
}

class _StatusIcon extends StatelessWidget {
  const _StatusIcon(this.status);

  final DownloadStatus status;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      DownloadStatus.pending => const Icon(
        Icons.hourglass_empty,
        color: Colors.grey,
        size: 20,
      ),
      DownloadStatus.downloading => const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.primary,
        ),
      ),
      DownloadStatus.completed => const Icon(
        Icons.check_circle,
        color: AppColors.primary,
        size: 20,
      ),
      DownloadStatus.failed => const Icon(
        Icons.error,
        color: Colors.redAccent,
        size: 20,
      ),
      DownloadStatus.stopped => const Icon(
        Icons.pause_circle,
        color: Colors.orangeAccent,
        size: 20,
      ),
    };
  }
}
