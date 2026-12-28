import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/generated/app_localizations.dart';

/// The green button that splits the open audio by itself.
class SplitButton extends StatelessWidget {
  /// Null while an audio is being analysed.
  final VoidCallback? onPressed;

  const SplitButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        disabledBackgroundColor: AppColors.surfaceElevated,
        disabledForegroundColor: Colors.grey,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        minimumSize: const Size(0, 34),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: const Icon(Icons.content_cut, size: 15),
      label: Text(
        AppLocalizations.of(context).split,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      onPressed: onPressed,
    );
  }
}
