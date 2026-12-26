import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Chooses which way of reading to show.
class RiwayaFilter extends StatelessWidget {
  const RiwayaFilter({
    super.key,
    required this.riwayat,
    required this.selected,
    required this.onChanged,
  });

  final List<String> riwayat;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            dropdownColor: AppColors.card,
            value: selected,
            iconEnabledColor: Colors.white70,
            style: const TextStyle(color: Colors.white),
            items: [
              for (final riwaya in riwayat)
                DropdownMenuItem(value: riwaya, child: Text(riwaya)),
            ],
            onChanged: (riwaya) {
              if (riwaya != null) onChanged(riwaya);
            },
          ),
        ),
      ),
    );
  }
}
