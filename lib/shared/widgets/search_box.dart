import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// The dark search box at the top of a list.
class SearchBox extends StatefulWidget {
  /// Null for a larger box, as wide as its place, with a button that empties
  /// it.
  final double? width;
  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final FocusNode? focusNode;

  const SearchBox({
    super.key,
    this.width,
    this.hint = 'Search...',
    required this.onChanged,
    this.controller,
    this.focusNode,
  });

  @override
  State<SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<SearchBox> {
  TextEditingController? _ownController;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  bool get _isLarge => widget.width == null;

  @override
  void dispose() {
    _ownController?.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final iconSize = _isLarge ? 19.0 : 16.0;
    final shape = OutlineInputBorder(
      borderRadius: BorderRadius.circular(_isLarge ? 22 : 20),
      borderSide: BorderSide.none,
    );
    return SizedBox(
      width: widget.width ?? double.infinity,
      child: TextField(
        controller: _controller,
        focusNode: widget.focusNode,
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: TextStyle(
            color: Colors.grey,
            fontSize: _isLarge ? 14 : 13,
          ),
          isDense: true,
          prefixIcon: Icon(Icons.search, size: iconSize, color: Colors.grey),
          suffixIcon: _isLarge ? _buildClearButton() : null,
          contentPadding: EdgeInsets.symmetric(vertical: _isLarge ? 12 : 0),
          filled: true,
          fillColor: AppColors.surfaceElevated,
          border: shape,
          focusedBorder: _isLarge
              ? shape.copyWith(
                  borderSide: const BorderSide(color: AppColors.primary),
                )
              : null,
        ),
        style: const TextStyle(color: Colors.white, fontSize: 14),
        onChanged: widget.onChanged,
      ),
    );
  }

  Widget _buildClearButton() {
    return ValueListenableBuilder(
      valueListenable: _controller,
      builder: (context, value, _) => value.text.isEmpty
          ? const SizedBox.shrink()
          : IconButton(
              tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
              icon: const Icon(Icons.close, size: 18, color: Colors.grey),
              onPressed: _clear,
            ),
    );
  }
}
