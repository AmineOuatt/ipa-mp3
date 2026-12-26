import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../services/download_service.dart';
import 'download_controls.dart';
import 'download_task_tile.dart';

void showDownloadQueue(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const DownloadQueueSheet(),
  );
}

class DownloadQueueSheet extends StatelessWidget {
  const DownloadQueueSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final service = DownloadService.instance;
    return FractionallySizedBox(
      heightFactor: 0.75,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.sheet,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: StreamBuilder(
          stream: service.tasksStream,
          initialData: service.tasks,
          builder: (context, snapshot) {
            final tasks = snapshot.data ?? const [];
            return Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[700],
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
                _buildHeader(context),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: DownloadControls(tasks, inSheet: true),
                ),
                const Divider(color: Colors.white12, height: 1),
                Expanded(
                  child: tasks.isEmpty
                      ? _buildEmpty()
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                          itemCount: tasks.length,
                          itemBuilder: (_, index) =>
                              DownloadTaskTile(tasks[index], inSheet: true),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(
            Icons.download_rounded,
            color: AppColors.primary,
            size: 24,
          ),
          const SizedBox(width: 8),
          const Text(
            'Download Queue',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white70),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_download_outlined, size: 48, color: Colors.grey),
          SizedBox(height: 12),
          Text(
            'No downloads in queue',
            style: TextStyle(color: Colors.grey, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
