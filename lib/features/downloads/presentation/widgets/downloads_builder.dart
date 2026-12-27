import 'package:flutter/material.dart';

import '../../../../models/download_task.dart';
import '../../../../services/download_service.dart';

/// Builds a widget again each time a download changes.
class DownloadsBuilder extends StatelessWidget {
  final Widget Function(List<DownloadTask> tasks) builder;

  const DownloadsBuilder({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<DownloadTask>>(
      stream: DownloadService.instance.tasksStream,
      initialData: DownloadService.instance.tasks,
      builder: (context, snapshot) => builder(snapshot.data ?? []),
    );
  }
}
