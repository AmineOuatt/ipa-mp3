import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../models/saved_audio_entry.dart';
import '../../auto_split_controller.dart';

/// Shows how far the analysis is, while there is one.
class AnalysisCard extends StatelessWidget {
  final AutoSplitController controller;

  /// The audio that is open. It may be another one than the analysed one.
  final SavedAudioEntry? openAudio;

  const AnalysisCard({
    super.key,
    required this.controller,
    required this.openAudio,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final audio = controller.audio;
        if (audio == null) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.fromLTRB(12, 6, 12, 2),
          padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 4, 10),
          decoration: BoxDecoration(
            color: AppColors.menu,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.findingAyahs(
                            (controller.progress * 100).floor(),
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          audio == openAudio ? l10n.keepListening : audio.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: controller.cancel,
                    child: Text(
                      l10n.cancel,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: LinearProgressIndicator(
                  value: controller.progress,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                  color: AppColors.primary,
                  backgroundColor: AppColors.border,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
