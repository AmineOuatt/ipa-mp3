import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../models/models.dart';
import '../../../../services/download_service.dart';
import '../../../downloads/presentation/widgets/download_queue_sheet.dart';
import '../../../downloads/presentation/widgets/downloads_builder.dart';

/// Downloads an audio that is played from the internet. It is a circle that
/// fills up during the download, and a tap on it opens the queue.
class DownloadButton extends StatelessWidget {
  final SavedAudioEntry audio;
  final VoidCallback onDownload;

  const DownloadButton({
    super.key,
    required this.audio,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DownloadsBuilder(
      builder: (_) {
        final task = DownloadService.instance.findTaskOf(audio.path);
        if (task != null && task.isActive) {
          return IconButton(
            tooltip: l10n.downloading,
            icon: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                value: task.progress > 0 ? task.progress : null,
                color: AppColors.primary,
                backgroundColor: Colors.white12,
                strokeWidth: 3,
              ),
            ),
            onPressed: () => showDownloadQueue(context),
          );
        }
        final hasFailed = task?.isFailed ?? false;
        return IconButton(
          tooltip: l10n.downloadNow,
          icon: Icon(
            hasFailed ? Icons.refresh : Icons.download_for_offline,
            color: hasFailed ? Colors.redAccent : Colors.white70,
            size: 22,
          ),
          onPressed: onDownload,
        );
      },
    );
  }
}
