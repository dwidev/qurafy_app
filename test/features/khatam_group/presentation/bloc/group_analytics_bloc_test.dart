import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_analytics.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/get_group_analytics_use_case.dart';
import 'package:qurafy_app/features/khatam_group/domain/usecases/watch_group_session_created_use_case.dart';
import 'package:qurafy_app/features/khatam_group/presentation/bloc/analytics/group_analytics_bloc.dart';

import 'fakes/fake_khatam_group_repository.dart';

KhatamGroupAnalytics _analytics() => KhatamGroupAnalytics(
  progress: const [],
  slots: const KhatamSlotBreakdown(
    done: 0,
    taken: 0,
    scheduled: 0,
    missed: 0,
    open: 0,
  ),
  contributions: const [],
  memberDetails: const [],
  currentStreak: 0,
  longestStreak: 0,
  averagePortionsPerDay: 0,
  rangeStart: DateTime(2026, 9, 1),
  rangeEnd: DateTime(2026, 9, 30),
);

void main() {
  test('ChangeAnalyticsWeek mengirim weekStart tanpa mereset bulan', () async {
    final repo = FakeKhatamGroupRepository()..analytics = _analytics();
    final bloc = GroupAnalyticsBloc(
      'grp-1',
      GetGroupAnalyticsUseCase(repo),
      WatchGroupSessionCreatedUseCase(repo),
    );
    addTearDown(bloc.close);

    final loaded = bloc.stream.firstWhere((s) => s.analytics != null);
    bloc.add(const LoadGroupAnalytics(month: 9, year: 2026));
    await loaded;

    final weeklyLoading = bloc.stream.firstWhere((s) => s.isWeeklyLoading);
    final weeklyDone = bloc.stream.firstWhere(
      (s) => !s.isWeeklyLoading && s.weekStart == '2026-09-14',
    );

    bloc.add(ChangeAnalyticsWeek(DateTime(2026, 9, 14)));
    await weeklyLoading;
    final state = await weeklyDone;

    expect(repo.lastAnalyticsWeekStart, '2026-09-14');
    expect(repo.lastAnalyticsMonth, 9);
    expect(repo.lastAnalyticsYear, 2026);
    expect(state.isWeeklyLoading, isFalse);
    expect(state.analytics, isNotNull);
  });
}
