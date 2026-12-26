import 'package:flutter/material.dart';

import '../../../../models/loop_bookmark.dart';
import '../../../../shared/widgets/search_box.dart';
import 'segment_tile.dart';

/// The saved segments of the open audio, with a search box.
class SegmentList extends StatefulWidget {
  const SegmentList({
    super.key,
    required this.segments,
    required this.selectedId,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
    required this.onMove,
  });

  final List<LoopBookmark> segments;
  final String? selectedId;
  final ValueChanged<LoopBookmark> onOpen;
  final ValueChanged<LoopBookmark> onRename;
  final ValueChanged<LoopBookmark> onDelete;

  /// Called with the old and the new place of a segment that was dragged.
  final void Function(int from, int to) onMove;

  @override
  State<SegmentList> createState() => _SegmentListState();
}

class _SegmentListState extends State<SegmentList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Saved Segments',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              if (widget.segments.isNotEmpty)
                SearchBox(
                  width: 140,
                  onChanged: (value) => setState(() => _query = value),
                ),
            ],
          ),
        ),
        Expanded(child: _buildList()),
      ],
    );
  }

  Widget _buildList() {
    if (widget.segments.isEmpty) {
      return const _Message('No segments saved yet.');
    }
    final matches = widget.segments
        .where((s) => s.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    if (matches.isEmpty) {
      return const _Message('No matching segments.');
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      itemCount: matches.length,
      onReorder: (from, to) {
        // The places in a filtered list are not those of the whole list.
        if (_query.isNotEmpty) return;
        widget.onMove(from, to > from ? to - 1 : to);
      },
      itemBuilder: (context, index) {
        final segment = matches[index];
        return SegmentTile(
          key: ValueKey(segment.id),
          segment: segment,
          index: index,
          isSelected: segment.id == widget.selectedId,
          onTap: () => widget.onOpen(segment),
          onRename: () => widget.onRename(segment),
          onDelete: () => widget.onDelete(segment),
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(text, style: const TextStyle(color: Colors.grey)),
    );
  }
}
