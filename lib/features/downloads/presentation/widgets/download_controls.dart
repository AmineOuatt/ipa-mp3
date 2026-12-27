import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../services/download_service.dart';
import 'downloads_builder.dart';

/// The buttons that act on all the downloads at once.
class DownloadControls extends StatelessWidget {
  /// The sheet has more room, so there the buttons have an icon.
  final bool inSheet;

  const DownloadControls({super.key, this.inSheet = false});

  @override
  Widget build(BuildContext context) {
    final service = DownloadService.instance;
    return DownloadsBuilder(
      builder: (tasks) => Row(
        mainAxisSize: inSheet ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (tasks.any((t) => t.isActive))
            _buildButton(
              'Stop All',
              Icons.stop_circle_outlined,
              Colors.orangeAccent,
              service.stopAll,
            ),
          if (tasks.any((t) => t.isStopped || t.isFailed))
            _buildButton(
              'Resume All',
              Icons.play_circle_outline,
              AppColors.primary,
              service.resumeAll,
            ),
          if (tasks.any((t) => t.isCompleted))
            _buildButton(
              inSheet ? 'Clear Done' : 'Clear',
              Icons.clear_all,
              Colors.grey,
              service.clearCompleted,
            ),
        ],
      ),
    );
  }

  Widget _buildButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    final text = Text(label, style: TextStyle(color: color, fontSize: 12));
    return inSheet
        ? TextButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: 16, color: color),
            label: text,
          )
        : TextButton(onPressed: onPressed, child: text);
  }
}
