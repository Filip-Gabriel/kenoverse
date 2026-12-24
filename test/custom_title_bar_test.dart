import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kenoverse/widgets/custom_title_bar.dart';

void main() {
  testWidgets('CustomTitleBar renders title and window action buttons', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          appBar: const CustomTitleBar(title: 'kenoverse'),
          body: const SizedBox(),
        ),
      ),
    );

    // Verify title text is displayed
    expect(find.text('kenoverse'), findsOneWidget);

    // Verify window control tooltips are present
    expect(find.byTooltip('Minimize'), findsOneWidget);
    expect(find.byTooltip('Maximize'), findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);
  });
}
