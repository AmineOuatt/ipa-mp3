import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

/// The small dark search box at the top of a list.
class SearchBox extends StatelessWidget {
  const SearchBox({super.key, required this.width, required this.onChanged});

  final double width;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search...',
          hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
          isDense: true,
          prefixIcon: const Icon(Icons.search, size: 16, color: Colors.grey),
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
