import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/monitoring/alice_service.dart'
    show navigatorKey;
import 'package:qurafy_app/core/widgets/qf_mini_toast.dart';

void main() {
  testWidgets('shows toast from a context above the Navigator', (tester) async {
    late BuildContext builderContext;

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: QurafyTheme.light,
        builder: (context, child) {
          builderContext = context;
          return child!;
        },
        home: const Scaffold(body: Text('home')),
      ),
    );

    QfMiniToast.show(
      builderContext,
      'Gagal memasang kunci',
      icon: LucideIcons.alertCircle,
    );
    await tester.pump();

    expect(find.text('Gagal memasang kunci'), findsOneWidget);
  });
}
