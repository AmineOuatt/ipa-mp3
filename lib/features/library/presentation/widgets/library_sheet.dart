import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/sheet_handle.dart';

/// The library as a sheet from the bottom, which can fill the whole screen.
class LibrarySheet extends StatefulWidget {
  /// Builds the library, with the controller of its list.
  final Widget Function(ScrollController controller) builder;

  const LibrarySheet({super.key, required this.builder});

  @override
  State<LibrarySheet> createState() => _LibrarySheetState();
}

class _LibrarySheetState extends State<LibrarySheet> {
  static const _defaultSize = 0.72;

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  bool get _isFullScreen =>
      _sheetController.isAttached && _sheetController.size > 0.8;

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  void _resizeTo(double size, {required int milliseconds}) {
    _sheetController.animateTo(
      size,
      duration: Duration(milliseconds: milliseconds),
      curve: Curves.easeOut,
    );
  }

  void _toggleFullScreen() {
    if (!_sheetController.isAttached) return;
    _resizeTo(_isFullScreen ? _defaultSize : 1.0, milliseconds: 300);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_isFullScreen) {
          _resizeTo(_defaultSize, milliseconds: 250);
        } else {
          Navigator.of(context).pop();
        }
      },
      child: DraggableScrollableSheet(
        controller: _sheetController,
        initialChildSize: _defaultSize,
        minChildSize: 0.35,
        maxChildSize: 1.0,
        snap: true,
        snapSizes: const [0.35, _defaultSize, 1.0],
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  SheetHandle(onTap: _toggleFullScreen),
                  Expanded(child: widget.builder(scrollController)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
