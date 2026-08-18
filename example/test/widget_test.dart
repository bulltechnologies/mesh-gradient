import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_gradient_example/main.dart';

void main() {
  testWidgets('Mesh gradient example app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Animated'), findsOneWidget);
    expect(find.text('Static'), findsOneWidget);
    expect(find.text('Points'), findsOneWidget);
  });
}
