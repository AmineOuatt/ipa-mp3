import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../models/models.dart';

/// Opens the mushaf of the whole audio. It is grey if the audio was not split,
/// and a tap says what to do.
class MushafButton extends StatelessWidget {
  final SavedAudioEntry? audio;
  final VoidCallback onOpen;

  const MushafButton({super.key, required this.audio, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasMushaf = audio?.hasMushaf ?? false;
    return IconButton(
      tooltip: l10n.showMushaf,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      icon: Icon(
        Icons.menu_book,
        color: hasMushaf ? AppColors.primary : Colors.white24,
        size: 24,
      ),
      onPressed: audio == null
          ? null
          : hasMushaf
          ? onOpen
          : () => ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.mushafUnknown))),
    );
  }
}
