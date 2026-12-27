import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// A small grey button with a text.
class PillButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final double fontSize;
  final double horizontalPadding;

  const PillButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.fontSize,
    required this.horizontalPadding,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: horizontalPadding,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
