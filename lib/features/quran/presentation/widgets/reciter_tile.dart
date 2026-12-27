import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

class ReciterTile extends StatelessWidget {
  final String name;
  final bool isFavorite;
  final VoidCallback onOpen;
  final VoidCallback onDownload;
  final VoidCallback onToggleFavorite;

  const ReciterTile({
    super.key,
    required this.name,
    required this.isFavorite,
    required this.onOpen,
    required this.onDownload,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: const CircleAvatar(
        backgroundColor: AppColors.surfaceElevated,
        radius: 25,
        child: Icon(Icons.person_outline, color: Colors.white70),
      ),
      title: Text(
        name,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: const Text(
        'Reciter',
        style: TextStyle(color: Colors.white54, fontSize: 12),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(
              Icons.download_for_offline_outlined,
              color: AppColors.primary,
              size: 22,
            ),
            tooltip: 'Download All Suwar',
            onPressed: onDownload,
          ),
          IconButton(
            icon: Icon(
              isFavorite ? Icons.favorite : Icons.favorite_border,
              color: isFavorite ? AppColors.primary : Colors.white54,
            ),
            onPressed: onToggleFavorite,
          ),
        ],
      ),
      onTap: onOpen,
    );
  }
}
