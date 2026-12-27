import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mp3/features/downloads/presentation/widgets/download_message.dart';

void main() {
  Future<BuildContext> openScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SizedBox())),
    );
    return tester.element(find.byType(SizedBox).first);
  }

  testWidgets('a download message goes away by itself after 2 seconds', (
    tester,
  ) async {
    final context = await openScreen(tester);
    showDownloadMessage(
      ScaffoldMessenger.of(context),
      'Added to download queue',
      navigator: Navigator.of(context),
    );
    await tester.pumpAndSettle();
    expect(find.text('Added to download queue'), findsOneWidget);
    expect(find.text('VIEW QUEUE'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Added to download queue'), findsNothing);
  });

  testWidgets('a long message and its button stay on one line on a phone', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 780)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final context = await openScreen(tester);
    showDownloadMessage(
      ScaffoldMessenger.of(context),
      'Queued 114 suwar into folder "A reciter with a very long name"',
      navigator: Navigator.of(context),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(SnackBar)).height, lessThan(70));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a new message takes the place of the last one', (tester) async {
    final context = await openScreen(tester);
    final messenger = ScaffoldMessenger.of(context);
    showDownloadMessage(messenger, 'First');
    await tester.pumpAndSettle();
    showDownloadMessage(messenger, 'Second');
    await tester.pumpAndSettle();
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
  });
}
