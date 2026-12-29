import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../models/models.dart';
import '../../../../shared/widgets/pull_up_sheet.dart';
import '../../../../shared/widgets/search_box.dart';
import '../../../../shared/widgets/sheet_handle.dart';
import '../../../auto_split/presentation/split_texts.dart';
import 'segment_filter.dart';
import 'segment_tile.dart';

/// The saved segments of the open audio, with a filter. It is in a
/// [PullUpSheet]: when it fills the screen, it also has a search box.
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
  late final PullUpSheetState _sheet = PullUpSheet.of(context);
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _sheet.slide.addStatusListener(_onSlide);
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  /// The search ends when the main page is back.
  void _onSlide(AnimationStatus status) {
    if (!mounted) return;
    if (status == AnimationStatus.reverse) _searchFocus.unfocus();
    if (status.isDismissed && _search.text.isNotEmpty) setState(_search.clear);
  }

  void _openSearch() {
    _sheet.open();
    _searchFocus.requestFocus();
  }

  /// The places in a shorter list are not those of the whole list.
  bool get _canMove =>
      _search.text.isEmpty && widget.filter == SegmentFilter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final matches = widget.filter
        .of(widget.segments)
        .where((s) => s.name.toLowerCase().contains(_search.text.toLowerCase()))
        .toList();
    final hasFilters = widget.segments.any((segment) => segment.kind != null);

    return PullUpArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SheetHandle(onTap: _sheet.toggle),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: AnimatedBuilder(
                animation: _sheet.slide,
                builder: (context, _) => _buildHeader(l10n),
              ),
            ),
          ),
          if (widget.segments.isNotEmpty)
            AnimatedBuilder(
              animation: _sheet.slide,
              builder: (context, _) => _buildSearch(l10n),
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
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n) {
    final size = _sheet.slide.value;
    return Row(
      children: [
        Expanded(
          child: Text(
            l10n.savedSegments,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: lerpDouble(16, 20, size),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        // The search box takes its place.
        if (widget.segments.isNotEmpty && size < 1)
          Opacity(
            opacity: 1 - size,
            child: IconButton(
              icon: const Icon(Icons.search, size: 20, color: Colors.grey),
              tooltip: l10n.search,
              visualDensity: VisualDensity.compact,
              onPressed: _openSearch,
            ),
          ),
        if (widget.splitButton != null) ...[
          const SizedBox(width: 6),
          widget.splitButton!,
        ],
      ],
    );
  }

  /// The search box, which grows with the sheet.
  Widget _buildSearch(AppLocalizations l10n) {
    final size = _sheet.slide.value;
    if (size == 0) return const SizedBox.shrink();
    return ClipRect(
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: size,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: SearchBox(
            hint: l10n.searchSegments,
            controller: _search,
            focusNode: _searchFocus,
            onChanged: (_) => setState(() {}),
          ),
        ),
      ),
    );
  }

  Widget _buildList(AppLocalizations l10n, List<LoopBookmark> matches) {
    if (widget.segments.isEmpty) return _buildMessage(l10n.noSegments);
    if (matches.isEmpty) return _buildMessage(l10n.noMatchingSegments);

    return ReorderableListView.builder(
      // A short list leaves the finger to the sheet.
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        12,
        4,
        12,
        8 + MediaQuery.paddingOf(context).bottom,
      ),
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
