import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/main.dart';

void main() {
  testWidgets('Showcase screen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that title is displayed.
    expect(find.text('Qurafy Components Showcase'), findsOneWidget);

    // Verify that TodayScheduleCard elements are visible.
    expect(find.text('Hari 3 dari 30'), findsOneWidget);

    // Verify that Hero Banner category label is visible.
    expect(find.text('KHATAM PLANNER'), findsOneWidget);

    // Verify that Stat grid elements are visible.
    expect(find.text('HARI KE'), findsOneWidget);
    expect(find.text('STREAK'), findsOneWidget);
    expect(find.text('SISA HAL'), findsOneWidget);
  });
}
