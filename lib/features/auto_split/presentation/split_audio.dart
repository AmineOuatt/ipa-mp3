import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../models/models.dart';
import '../../../services/audio_library.dart';
import '../../../services/auto_segments.dart';
import '../../../services/download_service.dart';
import '../../../services/recitation_analyser.dart';
import '../../downloads/presentation/widgets/download_message.dart';
import '../auto_split_controller.dart';
import 'split_texts.dart';
import 'widgets/split_choice_sheet.dart';
import 'widgets/split_result_sheet.dart';

/// Asks how to split [audio], listens to it, and saves its segments after the
/// user has checked them. Returns the kinds that were saved, or null.
///
/// An audio from the internet cannot be split: it can be downloaded instead,
/// with [download].
Future<Set<SegmentKind>?> splitAudio(
  BuildContext context, {
  required SavedAudioEntry audio,
  required AudioLibrary library,
  required AutoSplitController controller,
  required SavedAudioEntry? Function() openAudio,
  required VoidCallback download,
}) async {
  if (audio.isOnline) {
    final task = DownloadService.instance.findTaskOf(audio.path);
    if (task != null && task.isActive) {
      showDownloadMessage(
        ScaffoldMessenger.of(context),
        AppLocalizations.of(context).stillDownloading,
        navigator: Navigator.of(context),
      );
    } else if (await _askToDownload(context)) {
      download();
    }
    return null;
  }

  final first = await AutoSplitController.firstChoice(audio);
  if (!context.mounted) return null;
  final choice = await showSplitChoiceSheet(
    context,
    first: first,
    segments: audio.segments,
  );
  if (choice == null) return null;
  await AutoSplitController.remember(choice);

  final SplitResult? result;
  try {
    result = await controller.findAyahs(audio, choice.reading);
  } on AnalysisException catch (e) {
    if (context.mounted) _showMessage(context, _textOf(context, e.problem));
    return null;
  }
  // The user may have cancelled, or deleted the audio.
  if (result == null || !context.mounted) return null;
  if (library.find(audio.path) == null) return null;

  final kinds = await showSplitResultSheet(
    context,
    result: result,
    kinds: choice.kinds,
    // It says which audio, if the user has opened another one.
    audioName: openAudio() == audio ? null : audio.name,
  );
  if (kinds == null || !context.mounted) return null;
  final isAllowed = await _confirmReplace(context, audio, kinds);
  if (!isAllowed || !context.mounted) return null;

  final segments = makeSegments(
    found: result.ayahs,
    quran: result.quran,
    kinds: kinds,
    audioLength: result.audioLength,
    nameOf: AppLocalizations.of(context).segmentName,
    now: DateTime.now(),
  );
  final reading = result.quran.reading;
  final isSaved = await library.update(audio.path, (saved) {
    saved
      ..segments = replaceSegments(saved.segments, segments)
      ..ayahs = (saved.ayahs ?? AudioAyahs(reading, const {})).adding(
        reading,
        result!.ayahs,
      );
  });
  return isSaved ? kinds : null;
}

String _textOf(BuildContext context, AnalysisProblem problem) {
  final l10n = AppLocalizations.of(context);
  return switch (problem) {
    AnalysisProblem.isOnline => l10n.splitOnline,
    AnalysisProblem.notRecognised => l10n.splitNotRecognised,
    AnalysisProblem.cancelled || AnalysisProblem.failed => l10n.splitFailed,
  };
}

void _showMessage(BuildContext context, String message) => ScaffoldMessenger.of(
  context,
).showSnackBar(SnackBar(content: Text(message)));

Future<bool> _askToDownload(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return _ask(context, text: l10n.splitOnline, action: l10n.downloadNow);
}

/// Asks before the segments of the same [kinds] are replaced.
Future<bool> _confirmReplace(
  BuildContext context,
  SavedAudioEntry audio,
  Set<SegmentKind> kinds,
) async {
  final saved = audio.segments.map((segment) => segment.kind).toSet();
  final replaced = shownKinds.where(
    (kind) => kinds.contains(kind) && saved.contains(kind),
  );
  if (replaced.isEmpty) return true;

  final l10n = AppLocalizations.of(context);
  return _ask(
    context,
    title: l10n.replaceTitle,
    text: l10n.replaceText(replaced.map(l10n.kindLabel).join(', ')),
    action: l10n.replace,
  );
}

/// Shows a question. Returns whether the user has pressed [action].
Future<bool> _ask(
  BuildContext context, {
  String? title,
  required String text,
  required String action,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: title == null
          ? null
          : Text(title, style: const TextStyle(color: Colors.white)),
      content: Text(text, style: const TextStyle(color: Colors.white70)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            AppLocalizations.of(context).cancel,
            style: const TextStyle(color: Colors.grey),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action, style: const TextStyle(color: AppColors.primary)),
        ),
      ],
    ),
  );
  return answer ?? false;
}
