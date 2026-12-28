import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../models/models.dart';
import '../../../auto_split/presentation/split_texts.dart';

/// Which segments the list shows: all of them, one division of the Quran, or
/// those that the user made.
enum SegmentFilter {
  all(null),
  page(SegmentKind.page),
  rub(SegmentKind.rub),
  nisf(SegmentKind.nisf),
  hizb(SegmentKind.hizb),
  juz(SegmentKind.juz),
  mine(null);

  const SegmentFilter(this.kind);

  final SegmentKind? kind;

  /// The first of [kinds] in the menu.
  static SegmentFilter firstOf(Set<SegmentKind> kinds) =>
      values.firstWhere((filter) => kinds.contains(filter.kind));

  List<LoopBookmark> of(List<LoopBookmark> segments) => this == all
      ? segments
      : segments.where((segment) => segment.kind == kind).toList();

  String label(AppLocalizations l10n) => switch (this) {
    all => l10n.filterAll,
    mine => l10n.filterMine,
    _ => l10n.kindLabel(kind!),
  };
}

/// The button "Show: All", with its menu.
class SegmentFilterMenu extends StatelessWidget {
  final List<LoopBookmark> segments;
  final SegmentFilter filter;
  final ValueChanged<SegmentFilter> onChanged;

  const SegmentFilterMenu({
    super.key,
    required this.segments,
    required this.filter,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<SegmentFilter>(
      tooltip: '',
      onSelected: onChanged,
      position: PopupMenuPosition.under,
      color: AppColors.surfaceElevated,
      menuPadding: const EdgeInsets.all(4),
      constraints: const BoxConstraints(minWidth: 200),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      itemBuilder: (context) => [
        for (final choice in SegmentFilter.values)
          if (choice.of(segments).length case final count when count > 0)
            PopupMenuItem(
              value: choice,
              height: 40,
              padding: EdgeInsets.zero,
              child: _buildChoice(l10n, choice, count),
            ),
      ],
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 6, 6),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${l10n.show} ',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            Text(
              filter.label(l10n),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Icon(Icons.expand_more, color: Colors.white, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildChoice(AppLocalizations l10n, SegmentFilter choice, int count) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: choice == filter ? AppColors.selected : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              choice.label(l10n),
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
          const SizedBox(width: 24),
          Text(
            '$count',
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
