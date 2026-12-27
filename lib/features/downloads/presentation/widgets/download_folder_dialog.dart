import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import 'download_message.dart';

/// Asks in which folder to put many downloads, starts them with [start], and
/// says how many there are. Returns false if the user cancels.
///
/// [start] returns how many files are `skipped`, and how many `remaining`.
/// [message] is what to say when none are skipped.
Future<bool> downloadAsFolder(
  BuildContext context, {
  required String title,
  required String text,
  Color textColor = Colors.grey,
  required String label,
  required String initialName,
  required Widget Function(VoidCallback onPressed) confirmButton,
  required Future<Map<String, int>> Function(String folder) start,
  required String Function(int count, String folder) message,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  String name = initialName;

  final folder = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(title, style: const TextStyle(color: Colors.white)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: TextStyle(color: textColor, fontSize: 13)),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: initialName,
            onChanged: (value) => name = value,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: label,
              labelStyle: const TextStyle(color: Colors.grey),
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.grey),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.primary),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
          onPressed: () => Navigator.pop(context),
        ),
        confirmButton(() {
          final folder = name.trim();
          if (folder.isNotEmpty) Navigator.pop(context, folder);
        }),
      ],
    ),
  );
  if (folder == null) return false;

  final result = await start(folder);
  final skipped = result['skipped'] ?? 0;
  final remaining = result['remaining'] ?? 0;
  showDownloadMessage(
    messenger,
    skipped > 0
        ? '$skipped already downloaded, $remaining remaining'
        : message(remaining, folder),
    navigator: navigator,
  );
  return true;
}
