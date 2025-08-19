// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:my_app/main.dart';

void main() {
  testWidgets('Quiz start button and timer appear, then quiz begins', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Start screen
    expect(find.text('Квиз'), findsOneWidget);
    expect(find.text('Старт'), findsOneWidget);

    // Tap start
    await tester.tap(find.text('Старт'));
    await tester.pump();

    // Now should show question header and timer label
    expect(find.textContaining('Вопрос 1 из'), findsOneWidget);
    expect(find.textContaining('Таймер:'), findsOneWidget);
  });
}
