import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:mp3/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    await binding.setSurfaceSize(const Size(1200, 2000));

    await tester.pumpWidget(const AudioRepeaterApp());
    await tester.pumpAndSettle();

    // The title of the app bar.
    expect(find.text('No Audio Loaded'), findsOneWidget);

    await binding.setSurfaceSize(null);
  });
}
