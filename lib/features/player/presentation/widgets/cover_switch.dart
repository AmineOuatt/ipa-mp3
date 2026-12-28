import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/generated/app_localizations.dart';

/// Changes between the normal view of the segment player and the mushaf.
class CoverSwitch extends StatelessWidget {
  final bool showsMushaf;

  /// False when the ayahs of the audio are not known. The book is then grey,
  /// and a tap says what to do.
  final bool hasMushaf;
  final ValueChanged<bool> onChanged;

  const CoverSwitch({
    super.key,
    required this.showsMushaf,
    required this.hasMushaf,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildButton(
            icon: Icons.music_note,
            label: l10n.showCover,
            isChosen: !showsMushaf,
            onTap: () => onChanged(false),
          ),
          _buildButton(
            icon: Icons.menu_book,
            label: l10n.showMushaf,
            isChosen: showsMushaf,
            isEnabled: hasMushaf,
            onTap: () => hasMushaf
                ? onChanged(true)
                : ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(l10n.mushafUnknown))),
          ),
        ],
      ),
    );
  }

  Widget _buildButton({
    required IconData icon,
    required String label,
    required bool isChosen,
    bool isEnabled = true,
    required VoidCallback onTap,
  }) {
    return Semantics(
      label: label,
      button: true,
      selected: isChosen,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 36,
          height: 34,
          decoration: BoxDecoration(
            color: isChosen ? AppColors.primary : null,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 18,
            color: isChosen
                ? Colors.black
                : isEnabled
                ? Colors.white
                : Colors.white24,
          ),
        ),
      ),
    );
  }
}
