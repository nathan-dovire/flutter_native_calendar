import 'package:flutter_native_calendar_example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the home screen offers the editor and the full demo', (
    tester,
  ) async {
    await tester.pumpWidget(const ExampleApp());
    expect(find.text('Add to calendar'), findsOneWidget);
    expect(find.text('Full demo'), findsOneWidget);
  });
}
