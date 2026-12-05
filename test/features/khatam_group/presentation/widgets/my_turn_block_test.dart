import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/utils/reading_duration.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_relay_slot.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/relay_slot_session_summary.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/detail/group_detail_cards.dart';
import 'package:qurafy_app/features/quran/domain/entities/position.dart';

import '../../../../support/localized_test_app.dart';

void main() {
  const start = Position(
    page: 3,
    surah: 2,
    verse: 1,
    juz: 1,
    surahNameId: 'Al-Baqarah',
    surahNameArabic: 'البقرة',
  );
  const end = Position(
    page: 5,
    surah: 2,
    verse: 40,
    juz: 1,
    surahNameId: 'Al-Baqarah',
    surahNameArabic: 'البقرة',
  );
  const summary = RelaySlotSessionSummary(
    sessionCount: 2,
    totalDuration: ReadingDuration(seconds: 780, minutes: 13, hours: 0.2),
    lastReadPosition: start,
  );

  KhatamRelaySlot slotWith(RelayStatus status) => KhatamRelaySlot(
    id: 'slot-1',
    dayNumber: 1,
    date: DateTime(2026, 11, 13),
    timeRange: '05:00 – 14:00',
    verseRange: 'Al-Baqarah 1 – 40',
    start: start,
    end: end,
    verseCount: 40,
    status: status,
    isMe: true,
    sessionSummary: summary,
  );

  Widget buildSubject(KhatamRelaySlot slot, {VoidCallback? onShare}) {
    return localizedTestApp(
      Scaffold(
        body: MyTurnBlock(slot: slot, onRead: () {}, onShare: onShare),
      ),
      theme: QurafyTheme.light,
    );
  }

  testWidgets(
    'kartu tuntas: riwayat sesi disembunyikan, tombol bagikan tampil',
    (tester) async {
      await tester.pumpWidget(
        buildSubject(slotWith(RelayStatus.done), onShare: () {}),
      );

      expect(find.byIcon(LucideIcons.history), findsNothing);
      expect(find.byIcon(LucideIcons.share2), findsOneWidget);
    },
  );

  testWidgets('kartu belum tuntas: riwayat sesi tetap ada, tanpa bagikan', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(slotWith(RelayStatus.taken)));

    expect(find.byIcon(LucideIcons.history), findsOneWidget);
    expect(find.byIcon(LucideIcons.share2), findsNothing);
  });
}
