import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/startup/deferred_startup.dart';

void main() {
  testWidgets('tasks run after the first frame, not before it', (tester) async {
    final calls = <String>[];

    DeferredStartup.schedule(
      tasks: [() async => calls.add('audio'), () async => calls.add('push')],
    );

    expect(calls, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(calls, ['audio', 'push']);
  });
}
