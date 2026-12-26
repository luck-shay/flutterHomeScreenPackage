// ignore_for_file: deprecated_member_use

import 'package:example/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('malformed layout shows diagnostics and keeps healthy content', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ResilienceDemoScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Lenient recovery diagnostics'), findsOneWidget);
    expect(
      find.textContaining('sections[1] — invalid_section'),
      findsOneWidget,
    );
    expect(
      find.textContaining('sections[2].items[1] — invalid_item'),
      findsOneWidget,
    );
    expect(find.text('Healthy sections survive'), findsOneWidget);
    expect(find.text('Offer A'), findsOneWidget);
    expect(find.text('Offer B'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
