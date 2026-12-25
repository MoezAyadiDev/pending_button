import 'package:example/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the result of a button action', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pump();

    final button = find.text('Not synchronise function');
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();

    expect(find.text('true'), findsOneWidget);
  });
}
