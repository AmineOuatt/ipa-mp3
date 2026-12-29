import 'package:flutter/material.dart';

/// The small line at the top of a sheet.
class SheetHandle extends StatelessWidget {
  final VoidCallback onTap;

  const SheetHandle({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        width: double.infinity,
        alignment: Alignment.center,
        child: Container(
          width: 44,
          height: 5,
          decoration: BoxDecoration(
            color: Colors.grey[600],
            borderRadius: BorderRadius.circular(2.5),
          ),
        ),
      ),
    );
  }
}
