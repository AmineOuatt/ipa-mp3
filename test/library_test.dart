import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mp3/models/models.dart';
import 'package:mp3/services/audio_handler.dart';
import 'package:mp3/services/download_service.dart';

import 'support/samples.dart';
import 'support/test_app.dart';

void main() {
  group('library', () {
    final saved = phone(
      [audio('one', group: 'g'), audio('two', group: 'g'), audio('three')],
      [
        {'id': 'g', 'name': 'Folder', 'isExpanded': true},
      ],
    );

    testApp('renames an audio', (app) async {
      await app.openLibrary();
      await app.tap(menuOf('three'));
      await app.tap(find.text('Rename'));
      await app.enterName('3', 'SAVE');

      expect(
        [for (final e in await app.savedLibrary()) e['name']],
        ['3', 'one', 'two'],
      );
    }, saved: saved);

    testApp('deleting the open audio stops it', (app) async {
      await app.openLibrary();
      await app.tap(find.text('three'));
      await app.openLibrary();
      await app.tap(menuOf('three'));
      await app.tap(find.text('Delete'));

      expect(await app.savedLibrary(), hasLength(2));
      expect(appPlayer.playing, isFalse);
      expect(find.text('No Audio Loaded'), findsOneWidget);
    }, saved: saved);

    testApp('moves an audio out of its group', (app) async {
      await app.openLibrary();
      await app.tap(menuOf('one'));
      await app.tap(find.text('Move to group'));
      await app.tap(find.text('No Group'));

      final library = await app.savedLibrary();
      expect(library.singleWhere((e) => e['name'] == 'one')['groupId'], isNull);
    }, saved: saved);

    testApp('creates, renames and deletes a group', (app) async {
      await app.openLibrary();
      await app.tap(find.byIcon(Icons.add_circle));
      await app.enterName('New', 'CREATE');
      expect(
        [for (final g in await app.savedGroups()) g['name']],
        ['Folder', 'New'],
      );

      await app.openLibrary();
      await app.tap(menuOf('Folder'));
      await app.tap(find.text('Rename group'));
      await app.enterName('Old', 'RENAME');
      expect((await app.savedGroups()).first, {
        'id': 'g',
        'name': 'Old',
        'isExpanded': true,
      });
    }, saved: saved);

    testApp('keeps the audios of a deleted group', (app) async {
      await app.openLibrary();
      await app.tap(menuOf('Folder'));
      await app.tap(find.text('Delete group'));

      expect(await app.savedGroups(), isEmpty);
      final library = await app.savedLibrary();
      expect(library, hasLength(3));
      expect(library.map((e) => e['groupId']), everyElement(isNull));
    }, saved: saved);

    testApp('adds chosen audios to a group', (app) async {
      await app.openLibrary();
      await app.tap(find.byIcon(Icons.add_circle_outline));
      await app.tap(find.widgetWithText(CheckboxListTile, 'three'));
      await app.tap(find.text('ADD'));

      final library = await app.savedLibrary();
      expect(library.map((e) => e['groupId']), everyElement('g'));
    }, saved: saved);

    testApp('next and previous stay in the group, and go around', (app) async {
      await app.openLibrary();
      await app.tap(find.text('two'));
      await app.tap(find.byIcon(Icons.skip_next_rounded));
      expect(title('one'), findsOneWidget);
      await app.tap(find.byIcon(Icons.skip_previous_rounded));
      expect(title('two'), findsOneWidget);
    }, saved: saved);

    testApp('next works from the notification', (app) async {
      await app.openLibrary();
      await app.tap(find.text('one'));
      await appAudioHandler!.skipToNext();
      await app.settle();

      expect(title('two'), findsOneWidget);
      expect(appAudioHandler!.mediaItem.value!.title, 'two');
    }, saved: saved);

    testApp('receives finished downloads and their group', (app) async {
      DownloadService.instance.onGroupCreated!(AudioGroup(id: 'd', name: 'D'));
      DownloadService.instance.onAudioDownloaded!(
        SavedAudioEntry(path: '/d/1.mp3', name: 'new', groupId: 'd'),
      );
      await app.settle();

      expect((await app.savedGroups()).last['name'], 'D');
      expect((await app.savedLibrary()).map((e) => e['name']), contains('new'));
    }, saved: saved);

    testApp(
      'an audio downloaded again keeps what the user did with it',
      (app) async {
        DownloadService.instance.onGroupCreated!(
          AudioGroup(id: 'new', name: 'Sheikh'),
        );
        DownloadService.instance.onAudioDownloaded!(
          SavedAudioEntry(
            path: '/music/mine.mp3',
            name: 'Surah 1',
            groupId: 'new',
          ),
        );
        await app.settle();

        // It is still in the same group, and there are not two of them.
        final [group] = await app.savedGroups();
        expect((group['id'], group['name']), ('new', 'Sheikh'));
        final [entry] = await app.savedLibrary();
        expect((entry['name'], entry['groupId']), ('mine', 'new'));
        expect(entry['segments'], hasLength(1));
      },
      saved: phone(
        [
          audio('mine', group: 'old', segments: [segment('verse', 0, 5)]),
        ],
        [
          {'id': 'old', 'name': 'Sheikh', 'isExpanded': true},
        ],
      ),
    );
  });
}
