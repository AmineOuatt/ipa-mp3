import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../models/models.dart';
import '../../auto_split_controller.dart';
import '../split_texts.dart';
import 'split_sheet.dart';

/// Asks which mushaf to follow, and how to split the audio. Returns null if
/// the user cancels. [segments] are those that the audio already has.
Future<SplitChoice?> showSplitChoiceSheet(
  BuildContext context, {
  required SplitChoice first,
  required List<LoopBookmark> segments,
}) => openSplitSheet(
  context,
  _SplitChoiceSheet(first: first, segments: segments),
);

class _SplitChoiceSheet extends StatefulWidget {
  final SplitChoice first;
  final List<LoopBookmark> segments;

  const _SplitChoiceSheet({required this.first, required this.segments});

  @override
  State<_SplitChoiceSheet> createState() => _SplitChoiceSheetState();
}

class _SplitChoiceSheetState extends State<_SplitChoiceSheet> {
  late Reading _reading = widget.first.reading;
  late final Set<SegmentKind> _kinds = {...widget.first.kinds};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SplitSheet(
      title: l10n.splitTitle,
      subtitle: l10n.splitSubtitle,
      header: _buildReading(l10n),
      kinds: _kinds,
      hintOf: (kind) {
        final saved = widget.segments.where((s) => s.kind == kind).length;
        return saved == 0 ? l10n.kindHint(kind) : l10n.alreadySaved(saved);
      },
      onToggle: (kind) => setState(() {
        if (!_kinds.remove(kind)) _kinds.add(kind);
      }),
      cancelLabel: l10n.cancel,
      actionLabel: l10n.start,
      onAction: _kinds.isEmpty
          ? null
          : () => Navigator.pop(context, (reading: _reading, kinds: _kinds)),
    );
  }

  Widget _buildReading(AppLocalizations l10n) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.reading,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                l10n.readingHint,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final reading in Reading.values)
                _buildReadingButton(l10n, reading),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReadingButton(AppLocalizations l10n, Reading reading) {
    final isChosen = reading == _reading;
    return Semantics(
      selected: isChosen,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _reading = reading),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: isChosen ? AppColors.primary : null,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            l10n.readingLabel(reading),
            style: TextStyle(
              color: isChosen ? Colors.black : Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
