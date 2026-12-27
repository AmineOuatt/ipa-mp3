import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// Asks for a name. Returns it without the spaces around it, or null if the
/// user cancels. It may be empty.
Future<String?> showNameDialog(
  BuildContext context, {
  required String title,
  required String hint,
  required String action,
  String initialName = '',
}) {
  var name = initialName;
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(title, style: const TextStyle(color: Colors.white)),
      content: TextFormField(
        initialValue: initialName,
        onChanged: (value) => name = value,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.grey),
          enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: Colors.grey),
          ),
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: AppColors.primary),
          ),
        ),
        autofocus: true,
      ),
      actions: [
        TextButton(
          child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
          onPressed: () => Navigator.pop(context),
        ),
        TextButton(
          child: Text(action, style: const TextStyle(color: AppColors.primary)),
          onPressed: () => Navigator.pop(context, name.trim()),
        ),
      ],
    ),
  );
}
