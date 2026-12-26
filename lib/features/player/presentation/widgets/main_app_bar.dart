import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/generated/app_localizations.dart';

/// The name of the open audio, and the buttons that open the other screens.
class MainAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MainAppBar({
    super.key,
    required this.audioName,
    required this.onRename,
    required this.onOpenLibrary,
    required this.onOpenYoutube,
    required this.onOpenQuran,
    required this.onImport,
    required this.onOpenSettings,
  });

  /// Null when no audio is open.
  final String? audioName;
  final VoidCallback onRename;
  final VoidCallback onOpenLibrary;
  final VoidCallback onOpenYoutube;
  final VoidCallback onOpenQuran;
  final VoidCallback onImport;
  final VoidCallback onOpenSettings;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: GestureDetector(
        onTap: onRename,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                audioName ??
                    AppLocalizations.of(context)?.noAudioLoaded ??
                    'No Audio Loaded',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (audioName != null) ...const [
              SizedBox(width: 8),
              Icon(Icons.edit, size: 16, color: Colors.grey),
            ],
          ],
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.menu),
        onPressed: onOpenLibrary,
      ),
      actions: [
        IconButton(
          tooltip: 'YouTube Downloader',
          icon: const Icon(
            Icons.cloud_download_rounded,
            color: AppColors.primary,
          ),
          onPressed: onOpenYoutube,
        ),
        IconButton(
          tooltip: 'Browse Quran API',
          icon: const Icon(Icons.cloud_outlined, color: Colors.white),
          onPressed: onOpenQuran,
        ),
        IconButton(
          icon: const Icon(Icons.file_upload, color: AppColors.primary),
          onPressed: onImport,
        ),
        IconButton(
          tooltip: 'Settings',
          icon: const Icon(Icons.settings_outlined, color: Colors.white70),
          onPressed: onOpenSettings,
        ),
      ],
    );
  }
}
