import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/file_size_formatter.dart';
import '../../../../models/download_task.dart';
import '../../../../services/download_service.dart';

/// One download, with its progress and its buttons.
class DownloadTaskTile extends StatelessWidget {
  final DownloadTask task;

  /// The sheet is darker than the screen, so there the tile has a border.
  final bool inSheet;

  const DownloadTaskTile(this.task, {super.key, this.inSheet = false});

  @override
  Widget build(BuildContext context) {
    final showsProgress =
        task.status == DownloadStatus.downloading ||
        (task.isStopped && task.downloadedBytes > 0);

    return Container(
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
              _buildStatusIcon(),
              const SizedBox(width: 10),
              Expanded(child: _buildName()),
              ..._buildButtons(),
            ],
          ),
          if (showsProgress)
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

  Widget _buildStatusIcon() {
    if (task.status == DownloadStatus.downloading) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.primary,
        ),
      );
    }
    final (icon, color) = switch (task.status) {
      DownloadStatus.completed => (Icons.check_circle, AppColors.primary),
      DownloadStatus.failed => (Icons.error, Colors.redAccent),
      DownloadStatus.stopped => (Icons.pause_circle, Colors.orangeAccent),
      _ => (Icons.hourglass_empty, Colors.grey),
    };
    return Icon(icon, color: color, size: 20);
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

    return [
      if (task.isActive)
        _buildButton(
          'Stop',
          Icons.stop_circle_outlined,
          Colors.orangeAccent,
          () => service.stopTask(task.id),
        ),
      if (task.isStopped)
        _buildButton(
          'Resume',
          Icons.play_circle_outline,
          AppColors.primary,
          () => service.resumeTask(task.id),
        ),
      if (task.isFailed)
        _buildButton(
          'Retry',
          Icons.refresh,
          Colors.orangeAccent,
          () => service.resumeTask(task.id),
        ),
      if (task.isCompleted)
        _buildButton(
          'Remove',
          Icons.close,
          Colors.grey,
          () => service.removeTask(task.id),
          size: 18,
        )
      else if (!task.isActive)
        _buildButton(
          'Remove',
          Icons.delete_outline,
          Colors.redAccent,
          () => service.removeTask(task.id),
        ),
    ];
  }

  Widget _buildButton(
    String tooltip,
    IconData icon,
    Color color,
    VoidCallback onPressed, {
    double size = 20,
  }) {
    return IconButton(
      icon: Icon(icon, color: color, size: size),
      tooltip: tooltip,
      onPressed: onPressed,
    );
  }

  List<Widget> _buildProgress() {
    final percent = '${(task.progress * 100).toStringAsFixed(1)}%';
    final downloaded = formatFileSize(task.downloadedBytes, exact: inSheet);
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
            '$downloaded / $total',
            style: const TextStyle(color: Colors.grey, fontSize: 11),
          ),
        ],
      ),
    ];
  }
}
