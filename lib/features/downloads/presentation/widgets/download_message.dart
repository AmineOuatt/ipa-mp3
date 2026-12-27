import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import 'download_queue_sheet.dart';

/// Shows a small message about a download for two seconds. With a
/// [navigator], it has a button that opens the queue.
void showDownloadMessage(
  ScaffoldMessengerState messenger,
  String message, {
  NavigatorState? navigator,
}) {
  messenger
    // Several downloads in a row show the last message at once.
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 13),
        ),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: navigator == null ? 12 : 0,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
        // Otherwise a message with a button stays until it is pressed.
        persist: false,
        // Keeps the button on the same line as the message.
        actionOverflowThreshold: 1,
        action: navigator == null
            ? null
            : SnackBarAction(
                label: 'VIEW QUEUE',
                textColor: Colors.black,
                // The screen that added the downloads may be closed by then.
                onPressed: () => showDownloadQueue(navigator.context),
              ),
      ),
    );
}
