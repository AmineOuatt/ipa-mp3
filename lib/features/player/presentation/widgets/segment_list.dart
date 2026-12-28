import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../models/models.dart';
import '../../../../shared/widgets/search_box.dart';
import '../../../auto_split/presentation/split_texts.dart';
import 'segment_filter.dart';
import 'segment_tile.dart';

/// The saved segments of the open audio, with a filter and a search box.
class SegmentList extends StatefulWidget {
  final List<LoopBookmark> segments;

  /// The ayahs of the audio, to say which ones are in a segment.
  final AudioAyahs? ayahs;
  final String? selectedId;
  final SegmentFilter filter;
  final ValueChanged<SegmentFilter> onFilterChanged;

  /// The button that splits the audio. There is none if no audio is open.
  final Widget? splitButton;

  /// Shown above the segments.
  final Widget? card;

  final ValueChanged<LoopBookmark> onOpen;
  final ValueChanged<LoopBookmark> onRename;
  final ValueChanged<LoopBookmark> onDelete;

  /// Called with the old and the new place of a segment that was dragged.
  final void Function(int from, int to) onMove;

  const SegmentList({
    super.key,
    required this.segments,
    required this.ayahs,
    required this.selectedId,
    required this.filter,
    required this.onFilterChanged,
    this.splitButton,
    this.card,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
    required this.onMove,
  });

  @override
  State<SegmentList> createState() => _SegmentListState();
}

class _SegmentListState extends State<SegmentList> {
  bool _isSearching = false;
  String _searchQuery = '';

  /// The places in a shorter list are not those of the whole list.
  bool get _canMove =>
      _searchQuery.isEmpty && widget.filter == SegmentFilter.all;

  void _closeSearch() {
    setState(() {
      _isSearching = false;
      _searchQuery = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final matches = widget.filter
        .of(widget.segments)
        .where((s) => s.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
    final hasFilters = widget.segments.any((segment) => segment.kind != null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: _buildHeader(l10n),
          ),
        ),
        ?widget.card,
        if (hasFilters)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SegmentFilterMenu(
                  segments: widget.segments,
                  filter: widget.filter,
                  onChanged: widget.onFilterChanged,
                ),
                Text(
                  l10n.segmentCount(matches.length),
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
        Expanded(child: _buildList(l10n, matches)),
      ],
    );
  }

  Widget _buildHeader(AppLocalizations l10n) {
    return Row(
      children: [
        if (_isSearching)
          Expanded(
            child: SearchBox(
              width: double.infinity,
              hint: l10n.search,
              onChanged: (value) => setState(() => _searchQuery = value),
              onClose: _closeSearch,
            ),
          )
        else ...[
          Expanded(
            child: Text(
              l10n.savedSegments,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          if (widget.segments.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.search, size: 20, color: Colors.grey),
              tooltip: l10n.search,
              visualDensity: VisualDensity.compact,
              onPressed: () => setState(() => _isSearching = true),
            ),
        ],
        if (widget.splitButton != null) ...[
          const SizedBox(width: 6),
          widget.splitButton!,
        ],
      ],
    );
  }

  Widget _buildList(AppLocalizations l10n, List<LoopBookmark> matches) {
    if (widget.segments.isEmpty) return _buildMessage(l10n.noSegments);
    if (matches.isEmpty) return _buildMessage(l10n.noMatchingSegments);

    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      buildDefaultDragHandles: false,
      itemCount: matches.length,
      onReorder: (from, to) {
        if (_canMove) widget.onMove(from, to > from ? to - 1 : to);
      },
      itemBuilder: (context, index) {
        final segment = matches[index];
        return SegmentTile(
          key: ValueKey(segment.id),
          segment: segment,
          ayahs: l10n.ayahsOf(segment, widget.ayahs),
          index: index,
          isSelected: segment.id == widget.selectedId,
          canMove: _canMove,
          onTap: () => widget.onOpen(segment),
          onRename: () => widget.onRename(segment),
          onDelete: () => widget.onDelete(segment),
        );
      },
    );
  }

  Widget _buildMessage(String text) {
    return Center(
      child: Text(text, style: const TextStyle(color: Colors.grey)),
    );
  }
}
