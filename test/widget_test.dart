// Smoke test for Lumina.
//
// The app's real behaviour depends on device media and platform channels, so
// this test only asserts that the widget tree builds and the shell renders.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lumina/app.dart';

void main() {
  testWidgets('Lumina app builds and shows the library shell',
      (WidgetTester tester) async {
    await tester.pumpWidget(const LuminaApp());
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
