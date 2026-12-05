import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/startup/deferred_startup.dart';

void main() {
  testWidgets('tasks run after the first frame, not before it', (tester) async {
    final calls = <String>[];

    DeferredStartup.schedule(
      isOnboardingComplete: () => true,
      onboardingState: const Stream.empty(),
      requestPermission: () async => calls.add('permission'),
      tasks: [() async => calls.add('audio'), () async => calls.add('push')],
    );

    expect(calls, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(calls, containsAllInOrder(['audio', 'push', 'permission']));
  });

  testWidgets('permission waits for onboarding to complete', (tester) async {
    final onboarding = StreamController<bool>(sync: true);
    addTearDown(onboarding.close);
    var onboardingComplete = false;
    final calls = <String>[];

    DeferredStartup.schedule(
      isOnboardingComplete: () => onboardingComplete,
      onboardingState: onboarding.stream,
      requestPermission: () async => calls.add('permission'),
      tasks: [() async => calls.add('audio')],
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(calls, ['audio']);

    onboardingComplete = true;
    onboarding.add(true);
    await tester.pump();
    expect(calls, ['audio', 'permission']);
  });
}
