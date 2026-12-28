import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../models/segment_kind.dart';
import '../../auto_split_controller.dart';
import '../split_texts.dart';
import 'split_sheet.dart';

/// Shows what was found, with the number of segments, before it is saved.
/// Returns the kinds to save, or null if the user discards it.
Future<Set<SegmentKind>?> showSplitResultSheet(
  BuildContext context, {
  required SplitResult result,
  required Set<SegmentKind> kinds,
  String? audioName,
}) => openSplitSheet(
  context,
  _SplitResultSheet(result: result, kinds: kinds, audioName: audioName),
);

class _SplitResultSheet extends StatefulWidget {
  final SplitResult result;
  final Set<SegmentKind> kinds;
  final String? audioName;

  const _SplitResultSheet({
    required this.result,
    required this.kinds,
    required this.audioName,
  });

  @override
  State<_SplitResultSheet> createState() => _SplitResultSheetState();
}

class _SplitResultSheetState extends State<_SplitResultSheet> {
  late final Set<SegmentKind> _kinds = {...widget.kinds};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = widget.result;
    final warning = l10n.hardToHear(result);

    return SplitSheet(
      title: l10n.foundTitle(result),
      subtitle: [?widget.audioName, l10n.foundSummary(result)].join('\n'),
      footer: warning == null ? null : _buildWarning(warning),
      kinds: _kinds,
      hintOf: (kind) => l10n.segmentCount(result.counts[kind]!),
      onToggle: (kind) => setState(() {
        if (!_kinds.remove(kind)) _kinds.add(kind);
      }),
      cancelLabel: l10n.discard,
      actionLabel: l10n.saveSegments(result.countOf(_kinds)),
      onAction: _kinds.isEmpty ? null : () => Navigator.pop(context, _kinds),
    );
  }

  Widget _buildWarning(String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(color: AppColors.warningText, fontSize: 12),
      ),
    );
  }
}
