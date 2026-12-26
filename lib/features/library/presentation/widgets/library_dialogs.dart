import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/models.dart';

/// Asks which group an audio goes to. [onSelected] receives null when it should
/// be in none.
void showGroupPicker(
  BuildContext context, {
  required List<AudioGroup> groups,
  required ValueChanged<String?> onSelected,
}) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text('Move to Group', style: TextStyle(color: Colors.white)),
      content: SizedBox(
        width: 300,
        height: 200,
        child: ListView(
          children: [
            for (final group in [null, ...groups])
              ListTile(
                title: Text(
                  group?.name ?? 'No Group',
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () {
                  onSelected(group?.id);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
  );
}

/// Asks which audios to put in [group]. [onAdded] receives their paths.
void showAudioPicker(
  BuildContext context, {
  required AudioGroup group,
  required List<SavedAudioEntry> audios,
  required ValueChanged<Set<String>> onAdded,
}) {
  var query = '';
  final selected = <String>{};

  showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialogState) {
        final matches = audios
            .where((a) => a.name.toLowerCase().contains(query.toLowerCase()))
            .toList();

        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            'Add audios to ${group.name}',
            style: const TextStyle(color: Colors.white),
          ),
          content: SizedBox(
            width: 360,
            height: 420,
            child: Column(
              children: [
                TextField(
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Search audio...',
                    hintStyle: TextStyle(color: Colors.grey),
                    prefixIcon: Icon(Icons.search, color: Colors.grey),
                  ),
                  onChanged: (value) => setDialogState(() => query = value),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: matches.isEmpty
                      ? const Center(
                          child: Text(
                            'No audio found',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          itemCount: matches.length,
                          itemBuilder: (context, index) {
                            final audio = matches[index];
                            return CheckboxListTile(
                              value: selected.contains(audio.path),
                              activeColor: AppColors.primary,
                              title: Text(
                                audio.name,
                                style: const TextStyle(color: Colors.white),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                audio.groupId == null
                                    ? 'Ungrouped'
                                    : 'In another group',
                                style: const TextStyle(color: Colors.grey),
                              ),
                              controlAffinity: ListTileControlAffinity.leading,
                              onChanged: (value) => setDialogState(() {
                                value == true
                                    ? selected.add(audio.path)
                                    : selected.remove(audio.path);
                              }),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () {
                onAdded(selected);
                Navigator.pop(context);
              },
              child: const Text(
                'ADD',
                style: TextStyle(color: AppColors.primary),
              ),
            ),
          ],
        );
      },
    ),
  );
}

/// Tells that an audio is already saved, and asks whether to open it again.
Future<bool> confirmReuse(BuildContext context, String name) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.surface,
      title: const Text(
        'Audio Already in Library',
        style: TextStyle(color: Colors.white),
      ),
      content: Text(
        'This voice is already in your library:\n\n"$name"\n\n'
        'Do you want to use it again?',
        style: const TextStyle(color: Colors.white70),
      ),
      actions: [
        TextButton(
          child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
          onPressed: () => Navigator.pop(context, false),
        ),
        TextButton(
          child: const Text(
            'USE ANYWAY',
            style: TextStyle(color: AppColors.primary),
          ),
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
