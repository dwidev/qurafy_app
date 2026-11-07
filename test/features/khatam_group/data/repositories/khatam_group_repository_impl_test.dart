import 'package:qurafy_app/core/utils/reading_duration.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qurafy_app/features/khatam_group/data/datasources/khatam_group_remote_data_source.dart';
import 'package:qurafy_app/features/khatam_group/data/repositories/khatam_group_repository_impl.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_changed_event.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/group_session_created_result.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_reading_session.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_relay_slot.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/relay_slot_member.dart';
import 'package:qurafy_app/features/khatam_group/domain/repositories/khatam_group_repository.dart';
import 'package:qurafy_app/features/khatam_group/domain/services/khatam_group_widget_data_service.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';

class MockKhatamGroupRemoteDataSource extends Mock
    implements KhatamGroupRemoteDataSource {}

class MockKhatamGroupWidgetDataService extends Mock
    implements KhatamGroupWidgetDataService {}

/// Kanal `onGroupChanged` adalah kontrak lintas layar: kartu Khatam Bareng di
/// dashboard hanya bisa ikut mutakhir kalau tiap method mutasi benar-benar
/// memancarkan kabar. Tes ini mengunci kontrak itu method per method, supaya
/// penambahan method mutasi baru tidak diam-diam lupa memancarkan.
void main() {
  late MockKhatamGroupRemoteDataSource remote;
  late MockKhatamGroupWidgetDataService widgetData;
  late KhatamGroupRepositoryImpl repository;

  final group = KhatamGroup(
    id: 'grp-1',
    name: 'Khatam Keluarga',
    mode: KhatamGroupMode.estafet,
    targetDate: DateTime(2026, 10, 6),
    memberCount: 6,
    collectiveProgressPercent: 42,
  );

  setUp(() {
    remote = MockKhatamGroupRemoteDataSource();
    widgetData = MockKhatamGroupWidgetDataService();
    when(() => widgetData.sync(any())).thenAnswer((_) async {});
    when(() => widgetData.clear()).thenAnswer((_) async {});
    repository = KhatamGroupRepositoryImpl(remote, widgetData);
  });

  // Matcher `any()` pada parameter bertipe kelas konkret butuh contoh fallback.
  setUpAll(() {
    registerFallbackValue(
      const CreateGroupParams(name: 'x', targetDate: '2026-01-01'),
    );
    registerFallbackValue(const JoinGroupParams(code: 'x'));
    registerFallbackValue(const UpdateGroupParams(groupId: 'x'));
    registerFallbackValue(
      CreateGroupReadingSessionParams(
        groupId: 'x',
        slotId: 'x',
        start: const Position(
          page: 1,
          surah: 1,
          verse: 1,
          juz: 1,
          surahNameId: 'Al-Fatihah',
          surahNameArabic: 'الفاتحة',
        ),
        startedAt: DateTime(2026),
        endedAt: DateTime(2026),
        durationSeconds: 0,
      ),
    );
  });

  test('createGroup memancarkan kind=created beserta grupnya', () async {
    when(() => remote.createGroup(any())).thenAnswer((_) async => group);

    final emitted = expectLater(
      repository.onGroupChanged,
      emits(
        isA<GroupChangedEvent>()
            .having((e) => e.kind, 'kind', GroupChangeKind.created)
            .having((e) => e.groupId, 'groupId', 'grp-1')
            .having((e) => e.group, 'group', group),
      ),
    );

    await repository.createGroup(
      const CreateGroupParams(
        name: 'Khatam Keluarga',
        targetDate: '2026-10-06',
      ),
    );

    await emitted;
  });

  test('joinGroup memancarkan kind=joined dari grup hasil gabung', () async {
    when(() => remote.joinGroup(any())).thenAnswer(
      (_) async => JoinGroupResult(group: group, portionsRecalculated: true),
    );

    final emitted = expectLater(
      repository.onGroupChanged,
      emits(
        isA<GroupChangedEvent>()
            .having((e) => e.kind, 'kind', GroupChangeKind.joined)
            .having((e) => e.groupId, 'groupId', 'grp-1'),
      ),
    );

    await repository.joinGroup(const JoinGroupParams(code: 'QRF-1'));

    await emitted;
  });

  test('acceptGroupInvitation juga memancarkan kind=joined', () async {
    when(() => remote.acceptGroupInvitation('grp-1'))
        .thenAnswer((_) async => group);

    final emitted = expectLater(
      repository.onGroupChanged,
      emits(
        isA<GroupChangedEvent>().having(
          (e) => e.kind,
          'kind',
          GroupChangeKind.joined,
        ),
      ),
    );

    await repository.acceptGroupInvitation('grp-1');

    await emitted;
  });

  test('updateGroup memancarkan kind=updated', () async {
    when(() => remote.updateGroup(any())).thenAnswer((_) async => group);

    final emitted = expectLater(
      repository.onGroupChanged,
      emits(
        isA<GroupChangedEvent>().having(
          (e) => e.kind,
          'kind',
          GroupChangeKind.updated,
        ),
      ),
    );

    await repository.updateGroup(
      const UpdateGroupParams(groupId: 'grp-1', name: 'Baru'),
    );

    await emitted;
  });

  test('startGroup memancarkan kind=started', () async {
    when(() => remote.startGroup('grp-1', force: false, startNow: false))
        .thenAnswer((_) async => group);

    final emitted = expectLater(
      repository.onGroupChanged,
      emits(
        isA<GroupChangedEvent>().having(
          (e) => e.kind,
          'kind',
          GroupChangeKind.started,
        ),
      ),
    );

    await repository.startGroup('grp-1');

    await emitted;
  });

  test('leaveGroup memancarkan kind=left tanpa payload grup', () async {
    when(() => remote.leaveGroup('grp-1')).thenAnswer((_) async {});

    final emitted = expectLater(
      repository.onGroupChanged,
      emits(
        isA<GroupChangedEvent>()
            .having((e) => e.kind, 'kind', GroupChangeKind.left)
            .having((e) => e.groupId, 'groupId', 'grp-1')
            .having((e) => e.group, 'group', isNull),
      ),
    );

    await repository.leaveGroup('grp-1');

    await emitted;
    verify(() => widgetData.clear()).called(1);
  });

  test('deleteGroup memancarkan kind=deleted tanpa payload grup', () async {
    when(() => remote.deleteGroup('grp-1')).thenAnswer((_) async {});

    final emitted = expectLater(
      repository.onGroupChanged,
      emits(
        isA<GroupChangedEvent>()
            .having((e) => e.kind, 'kind', GroupChangeKind.deleted)
            .having((e) => e.groupId, 'groupId', 'grp-1'),
      ),
    );

    await repository.deleteGroup('grp-1');

    await emitted;
  });

  test('restoreGroup memancarkan kind=restored', () async {
    when(() => remote.restoreGroup('grp-1')).thenAnswer((_) async => group);

    final emitted = expectLater(
      repository.onGroupChanged,
      emits(
        isA<GroupChangedEvent>().having(
          (e) => e.kind,
          'kind',
          GroupChangeKind.restored,
        ),
      ),
    );

    await repository.restoreGroup('grp-1');

    await emitted;
  });

  test('createGroupReadingSession memancarkan kind=progressChanged + progres kolektif', () async {
    final result = GroupSessionCreatedResult(
      session: KhatamGroupReadingSession(
        id: 'sess-1',
        groupId: 'grp-1',
        slotId: 'slot-1',
        start: const Position(
          page: 1,
          surah: 1,
          verse: 1,
          juz: 1,
          surahNameId: 'Al-Fatihah',
          surahNameArabic: 'الفاتحة',
        ),
        startedAt: DateTime(2026, 9, 6),
        duration: ReadingDuration(seconds: 60, minutes: 1, hours: 0.0),
      ),
      slot: KhatamRelaySlot(
        id: 'slot-1',
        dayNumber: 1,
        date: DateTime(2026, 9, 6),
        timeRange: '05:00 – 14:00',
        verseRange: 'Al-Baqarah 41 – 60',
        status: RelayStatus.done,
        member: const RelaySlotMember(id: 'u-1', name: 'Kamu'),
      ),
      collectiveProgressPercent: 55,
    );
    when(() => remote.createGroupReadingSession(any()))
        .thenAnswer((_) async => result);

    final emitted = expectLater(
      repository.onGroupChanged,
      emits(
        isA<GroupChangedEvent>()
            .having((e) => e.kind, 'kind', GroupChangeKind.progressChanged)
            .having((e) => e.groupId, 'groupId', 'grp-1')
            .having((e) => e.collectiveProgressPercent, 'progress', 55),
      ),
    );

    await repository.createGroupReadingSession(
      CreateGroupReadingSessionParams(
        groupId: 'grp-1',
        slotId: 'slot-1',
        start: const Position(
          page: 1,
          surah: 1,
          verse: 1,
          juz: 1,
          surahNameId: 'Al-Fatihah',
          surahNameArabic: 'الفاتحة',
        ),
        startedAt: DateTime(2026, 9, 6),
        endedAt: DateTime(2026, 9, 6, 0, 1),
        // Request pembuatan sesi grup tetap memakai `durationSeconds`
        // (integer) sesuai contract §3.20.20 — hanya *response* yang berupa
        // objek `duration`.
        durationSeconds: 60,
      ),
    );

    await emitted;
  });

  test('getMyGroup (baca saja) tidak memancarkan apa pun', () async {
    when(() => remote.getMyGroup()).thenAnswer((_) async => group);

    var emitted = false;
    final subscription = repository.onGroupChanged.listen((_) {
      emitted = true;
    });

    await repository.getMyGroup();
    await Future<void>.delayed(Duration.zero);

    expect(emitted, isFalse);
    verify(() => widgetData.sync(group)).called(1);
    await subscription.cancel();
  });
}
