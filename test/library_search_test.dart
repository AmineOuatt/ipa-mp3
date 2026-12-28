import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mp3/features/library/presentation/widgets/library_tiles.dart';

import 'support/samples.dart';
import 'support/test_app.dart';

void main() {
  final saved = phone(
    [
      audio('Alone'),
      audio('Sheikh - Kahf', group: '1'),
      audio('Rain', group: '2'),
    ],
    [
      {'id': '1', 'name': 'Sheikh', 'isExpanded': false},
      {'id': '2', 'name': 'Sounds', 'isExpanded': true},
    ],
  );

  Future<void> search(TestApp app, String text) async {
    await app.tester.enterText(find.byType(TextField), text);
    await app.settle();
  }

  testApp('the search shows the audios of folders without the folders', (
    app,
  ) async {
    await app.openLibrary();
    expect(find.byType(GroupTile), findsNWidgets(2));
    expect(find.text('Sheikh - Kahf'), findsNothing);

    await search(app, 'kahf ');
    expect(find.byType(GroupTile), findsNothing);
    expect(find.byType(AudioTile), findsOneWidget);
    expect(find.text('Sheikh - Kahf'), findsOneWidget);

    await app.tap(find.text('Sheikh - Kahf'));
    expect(title('Sheikh - Kahf'), findsOneWidget);
  }, saved: saved);

  testApp('the folders come back when the search is cleared', (app) async {
    await app.openLibrary();
    await search(app, 'nothing like this');
    expect(find.byType(GroupTile), findsNothing);
    expect(find.text('No audios found'), findsOneWidget);

    await search(app, '');
    expect(find.byType(GroupTile), findsNWidgets(2));
    expect(find.byType(AudioTile), findsNWidgets(2));
  }, saved: saved);
}
