import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/download_task.dart';
import '../../../../services/download_service.dart';

/// The buttons that act on every download at once.
class DownloadControls extends StatelessWidget {
  const DownloadControls(this.tasks, {super.key, this.inSheet = false});

  final List<DownloadTask> tasks;

  /// The sheet has more room, so there the buttons have an icon.
  final bool inSheet;

  @override
  Widget build(BuildContext context) {
    final service = DownloadService.instance;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (tasks.any((task) => task.isActive))
          _button(
            'Stop All',
            Icons.stop_circle_outlined,
            Colors.orangeAccent,
            service.stopAll,
          ),
        if (tasks.any((task) => task.isStopped || task.isFailed))
          _button(
            'Resume All',
            Icons.play_circle_outline,
            AppColors.primary,
            service.resumeAll,
          ),
        if (tasks.any((task) => task.isCompleted))
          _button(
            inSheet ? 'Clear Done' : 'Clear',
            Icons.clear_all,
            Colors.grey,
            service.clearCompleted,
          ),
      ],
    );
  }

  Widget _button(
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
