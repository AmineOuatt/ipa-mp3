import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import 'sliding_state.dart';

/// A page with a panel beside it, that a swipe from left to right brings in.
/// In Arabic, the sides are the other way round.
///
/// The sliders of the page keep their own swipes, because they are inside it.
class SidePanel extends StatefulWidget {
  final Widget page;
  final Widget panel;

  const SidePanel({super.key, required this.page, required this.panel});

  @override
  State<SidePanel> createState() => SidePanelState();
}

class SidePanelState extends State<SidePanel>
    with SingleTickerProviderStateMixin, SlidingState {
  @override
  void initState() {
    super.initState();
    // The search box of the panel, or of the page.
    slide.addStatusListener((status) {
      if (!status.isCompleted) FocusManager.instance.primaryFocus?.unfocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    return closedByBack(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = min(constraints.maxWidth * 0.87, 360.0);
          return GestureDetector(
            onHorizontalDragUpdate: (details) =>
                dragBy(details.primaryDelta! * direction / width),
            onHorizontalDragEnd: (details) =>
                endDrag(details.primaryVelocity! * direction / width),
            child: Stack(
              fit: StackFit.expand,
              children: [
                widget.page,
                AnimatedBuilder(
                  animation: slide,
                  child: _buildPanel(width),
                  builder: (context, panel) => slide.isDismissed
                      ? const SizedBox.shrink()
                      : _buildOpen(context, panel!, direction),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOpen(BuildContext context, Widget panel, int direction) {
    return BlockSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            label: MaterialLocalizations.of(context).modalBarrierDismissLabel,
            child: GestureDetector(
              onTap: close,
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.62 * slide.value),
              ),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionalTranslation(
              translation: Offset((slide.value - 1) * direction, 0),
              child: panel,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPanel(double width) {
    return SizedBox(
      width: width,
      height: double.infinity,
      child: Material(
        color: AppColors.sheet,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadiusDirectional.horizontal(
            end: Radius.circular(24),
          ),
          side: BorderSide(color: AppColors.border),
        ),
        child: SafeArea(bottom: false, child: widget.panel),
      ),
    );
  }
}
