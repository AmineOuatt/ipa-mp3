import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../models/loop_bookmark.dart';

/// One segment in the list of the open audio.
class SegmentTile extends StatelessWidget {
  final LoopBookmark segment;

  /// For example `67:1 to 67:30`, if it is known.
  final String? ayahs;
  final int index;
  final bool isSelected;

  /// Whether it can be dragged to another place.
  final bool canMove;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const SegmentTile({
    super.key,
    required this.segment,
    this.ayahs,
    required this.index,
    required this.isSelected,
    required this.canMove,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final format = segment.kind == null ? formatDurationWithMs : formatDuration;
    final times = '${format(segment.start)} - ${format(segment.end)}';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.selected : AppColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isSelected ? AppColors.selectedBorder : AppColors.border,
        ),
      ),
      child: ListTile(
        dense: true,
        minVerticalPadding: 4,
        contentPadding: const EdgeInsetsDirectional.only(start: 12, end: 2),
        leading: Icon(
          Icons.bookmark,
          size: 18,
          color: isSelected ? AppColors.selectedIcon : Colors.grey,
        ),
        onTap: onTap,
        title: Text(
          segment.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: isSelected ? AppColors.selectedTitle : Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          [?ayahs, times].join(', '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: isSelected ? AppColors.selectedText : Colors.grey,
            fontSize: 12,
          ),
        ),
        trailing: Wrap(
          spacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (canMove)
              ReorderableDragStartListener(
                index: index,
                child: const Icon(
                  Icons.drag_indicator,
                  color: Colors.grey,
                  size: 18,
                ),
              ),
            _smallButton(
              const Icon(Icons.edit, color: Colors.grey, size: 17),
              onRename,
            ),
            _smallButton(
              const Icon(
                Icons.delete_outline,
                color: Colors.redAccent,
                size: 18,
              ),
              onDelete,
            ),
          ],
        ),
      ),
    );
  }

  Widget _smallButton(Icon icon, VoidCallback onPressed) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 28, height: 28),
      padding: EdgeInsets.zero,
      icon: icon,
      onPressed: onPressed,
    );
  }
}
