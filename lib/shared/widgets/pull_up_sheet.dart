import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import 'sliding_state.dart';

/// A page with a sheet under it, that can be pulled up over the whole page.
class PullUpSheet extends StatefulWidget {
  final Widget page;

  /// It needs a [PullUpArea], where the finger pulls.
  final Widget sheet;

  const PullUpSheet({super.key, required this.page, required this.sheet});

  /// The sheet that [context] is in.
  static PullUpSheetState of(BuildContext context) =>
      context.findAncestorStateOfType<PullUpSheetState>()!;

  @override
  State<PullUpSheet> createState() => PullUpSheetState();
}

class PullUpSheetState extends State<PullUpSheet>
    with SingleTickerProviderStateMixin, SlidingState {
  /// How far the sheet moves, from the end of the page to the top.
  double _way = 1;

  void toggle() => slide.value > 0.5 ? close() : open();

  /// Whether a list that is at its top is pulling the sheet down.
  bool _isPulledByList = false;

  void _onScroll(ScrollNotification scroll) {
    // The text in a search box scrolls to the side.
    if (scroll.metrics.axis != Axis.vertical) return;
    if (scroll is OverscrollNotification) {
      if (scroll.overscroll >= 0 || scroll.dragDetails == null) return;
      _isPulledByList = true;
      dragBy(scroll.overscroll / _way);
    } else if (scroll is ScrollEndNotification && _isPulledByList) {
      _isPulledByList = false;
      endDrag(-(scroll.dragDetails?.primaryVelocity ?? 0) / _way);
    }
  }

  @override
  Widget build(BuildContext context) {
    return closedByBack(
      child: CustomMultiChildLayout(
        delegate: _SheetLayout(slide, (way) => _way = max(way, 1)),
        children: [
          LayoutId(id: _Part.page, child: widget.page),
          LayoutId(
            id: _Part.sheet,
            child: AnimatedBuilder(
              animation: slide,
              child: widget.sheet,
              builder: (context, sheet) => BlockSemantics(
                blocking: slide.isCompleted,
                child: Material(
                  color: AppColors.surface,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24 * (1 - slide.value)),
                    ),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: MediaQuery.paddingOf(context).top * slide.value,
                    ),
                    child: sheet,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The part of a [PullUpSheet] that is held to pull it up or down. A list in it
/// scrolls first. At its top, it pulls the sheet down.
class PullUpArea extends StatelessWidget {
  final Widget child;

  const PullUpArea({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final sheet = PullUpSheet.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: (details) =>
          sheet.dragBy(-details.primaryDelta! / sheet._way),
      onVerticalDragEnd: (details) =>
          sheet.endDrag(-details.primaryVelocity! / sheet._way),
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          sheet._onScroll(notification);
          return false;
        },
        child: child,
      ),
    );
  }
}

enum _Part { page, sheet }

class _SheetLayout extends MultiChildLayoutDelegate {
  _SheetLayout(this.slide, this.onWay) : super(relayout: slide);

  /// The least that is seen of the sheet, when the page has no room for it.
  static const _peek = 140.0;

  /// A lower sheet has no room for its own buttons. The rest is then below the
  /// screen.
  static const _minHeight = 300.0;

  final Animation<double> slide;
  final ValueChanged<double> onWay;

  @override
  void performLayout(Size size) {
    final width = BoxConstraints.tightFor(width: size.width);
    final page = layoutChild(_Part.page, width);
    positionChild(_Part.page, Offset.zero);

    final way = min(page.height, max(0.0, size.height - _peek));
    onWay(way);
    final top = way * (1 - slide.value);
    final height = max(size.height - top, _minHeight);
    layoutChild(_Part.sheet, width.tighten(height: height));
    positionChild(_Part.sheet, Offset(0, top));
  }

  @override
  bool shouldRelayout(_SheetLayout oldDelegate) => slide != oldDelegate.slide;
}
