import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/buttons/qf_destructive_button.dart';

void main() {
  Widget createWidget({
    required String label,
    VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return MaterialApp(
      theme: QurafyTheme.light,
      home: Scaffold(
        body: QfDestructiveButton(
          label: label,
          onPressed: onPressed,
          isLoading: isLoading,
        ),
      ),
    );
  }

  testWidgets('renders label and handles tap', (tester) async {
    bool tapped = false;

    await tester.pumpWidget(
      createWidget(
        label: 'Batalkan Target Khatam',
        onPressed: () => tapped = true,
      ),
    );

    expect(find.text('Batalkan Target Khatam'), findsOneWidget);
    expect(find.byIcon(LucideIcons.trash2), findsOneWidget);

    await tester.tap(find.byType(QfDestructiveButton));
    await tester.pumpAndSettle();

    expect(tapped, isTrue);
  });

  testWidgets('shows loading indicator when isLoading is true', (tester) async {
    await tester.pumpWidget(
      createWidget(label: 'Batalkan Target Khatam', isLoading: true),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
