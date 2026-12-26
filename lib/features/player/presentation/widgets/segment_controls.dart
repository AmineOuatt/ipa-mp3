import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';

/// The buttons under a segment.
class SegmentControls extends StatelessWidget {
  const SegmentControls({
    super.key,
    required this.isPlaying,
    required this.isLooping,
    required this.onSkip,
    required this.onToggleLooping,
    required this.onPrevious,
    required this.onTogglePlaying,
    required this.onNext,
    required this.onEditBounds,
  });

  final bool isPlaying;
  final bool isLooping;
  final ValueChanged<Duration> onSkip;
  final VoidCallback onToggleLooping;
  final VoidCallback onPrevious;
  final VoidCallback onTogglePlaying;
  final VoidCallback onNext;
  final VoidCallback onEditBounds;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [_buildSkip('-5s', -5), _buildSkip('+5s', 5)],
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              icon: Icon(
                isLooping ? Icons.repeat_on : Icons.repeat,
                color: isLooping ? AppColors.primary : Colors.grey,
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                onToggleLooping();
              },
            ),
            IconButton(
              iconSize: 36,
              icon: const Icon(Icons.skip_previous, color: Colors.white),
              onPressed: () {
                HapticFeedback.mediumImpact();
                onPrevious();
              },
            ),
            Container(
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                iconSize: 48,
                padding: const EdgeInsets.all(16),
                icon: Icon(
                  isPlaying ? Icons.pause : Icons.play_arrow,
                  color: Colors.black,
                ),
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  onTogglePlaying();
                },
              ),
            ),
            IconButton(
              iconSize: 36,
              icon: const Icon(Icons.skip_next, color: Colors.white),
              onPressed: () {
                HapticFeedback.mediumImpact();
                onNext();
              },
            ),
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.white),
              tooltip: 'Edit segment bounds',
              onPressed: onEditBounds,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSkip(String label, int seconds) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onSkip(Duration(seconds: seconds));
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
