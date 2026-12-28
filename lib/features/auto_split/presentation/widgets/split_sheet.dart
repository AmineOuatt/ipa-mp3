import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/segment_kind.dart';
import '../split_texts.dart';
import '../../../../core/l10n/generated/app_localizations.dart';

/// Opens one of the two sheets of the auto split.
Future<T?> openSplitSheet<T>(BuildContext context, Widget sheet) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => sheet,
    );

/// What the two sheets have in common: a title, the divisions to choose, and
/// two buttons.
class SplitSheet extends StatelessWidget {
  final String title;
  final String subtitle;

  /// Between the title and the divisions.
  final Widget? header;

  /// Between the divisions and the buttons.
  final Widget? footer;

  final Set<SegmentKind> kinds;

  /// The second line of a division.
  final String Function(SegmentKind kind) hintOf;
  final ValueChanged<SegmentKind> onToggle;

  final String cancelLabel;
  final String actionLabel;

  /// Null while nothing is chosen.
  final VoidCallback? onAction;

  const SplitSheet({
    super.key,
    required this.title,
    required this.subtitle,
    this.header,
    this.footer,
    required this.kinds,
    required this.hintOf,
    required this.onToggle,
    required this.cancelLabel,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 12),
            if (header != null) ...[header!, const SizedBox(height: 12)],
            for (final kind in shownKinds)
              _KindRow(
                title: AppLocalizations.of(context).kindLabel(kind),
                hint: hintOf(kind),
                isChosen: kinds.contains(kind),
                onTap: () => onToggle(kind),
              ),
            if (footer != null) ...[const SizedBox(height: 4), footer!],
            const SizedBox(height: 12),
            _buildButtons(context),
          ],
        ),
      ),
    );
  }

  Widget _buildButtons(BuildContext context) {
    const size = Size(0, 48);
    return Row(
      children: [
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.surfaceElevated,
            foregroundColor: Colors.white,
            minimumSize: size,
          ),
          onPressed: () => Navigator.pop(context),
          child: Text(cancelLabel),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.black,
              disabledBackgroundColor: AppColors.surfaceElevated,
              disabledForegroundColor: Colors.grey,
              minimumSize: size,
            ),
            onPressed: onAction,
            child: Text(
              actionLabel,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}

/// One division, with its checkbox.
class _KindRow extends StatelessWidget {
  final String title;
  final String hint;
  final bool isChosen;
  final VoidCallback onTap;

  const _KindRow({
    required this.title,
    required this.hint,
    required this.isChosen,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(10);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        checked: isChosen,
        child: Material(
          color: isChosen ? AppColors.selected : AppColors.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: BorderSide(
              color: isChosen ? AppColors.selectedBorder : AppColors.border,
            ),
          ),
          child: InkWell(
            borderRadius: borderRadius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    isChosen ? Icons.check_box : Icons.check_box_outline_blank,
                    color: isChosen ? AppColors.primary : Colors.grey,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          hint,
                          style: TextStyle(
                            color: isChosen
                                ? AppColors.selectedText
                                : Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
