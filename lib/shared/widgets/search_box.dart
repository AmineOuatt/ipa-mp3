import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// The small dark search box at the top of a list.
class SearchBox extends StatelessWidget {
  final double width;
  final String hint;
  final ValueChanged<String> onChanged;

  /// For a box that opens when it is needed: it is ready to type, and has a
  /// button that closes it.
  final VoidCallback? onClose;

  const SearchBox({
    super.key,
    required this.width,
    this.hint = 'Search...',
    required this.onChanged,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: TextField(
        autofocus: onClose != null,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
          isDense: true,
          prefixIcon: const Icon(Icons.search, size: 16, color: Colors.grey),
          suffixIcon: onClose == null
              ? null
              : IconButton(
                  icon: const Icon(Icons.close, size: 16, color: Colors.grey),
                  visualDensity: VisualDensity.compact,
                  onPressed: onClose,
                ),
          contentPadding: EdgeInsets.zero,
          filled: true,
          fillColor: AppColors.surfaceElevated,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
        ),
        style: const TextStyle(color: Colors.white, fontSize: 14),
        onChanged: onChanged,
      ),
    );
  }
}
