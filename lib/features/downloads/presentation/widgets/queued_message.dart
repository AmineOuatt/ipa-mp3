import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import 'download_queue_sheet.dart';

/// Says that downloads were added, with a button that opens the queue.
void showQueuedMessage(
  ScaffoldMessengerState messenger,
  NavigatorState navigator,
  String message, {
  Duration duration = const Duration(seconds: 4),
}) {
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: AppColors.primary,
      duration: duration,
      action: SnackBarAction(
        label: 'VIEW QUEUE',
        textColor: Colors.black,
        // The screen that added the downloads may be closed by then.
        onPressed: () => showDownloadQueue(navigator.context),
      ),
    ),
  );
}
