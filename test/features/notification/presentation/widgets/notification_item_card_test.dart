import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/colors.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_category.dart';
import 'package:qurafy_app/features/notification/domain/entities/notification_item.dart';
import 'package:qurafy_app/features/notification/presentation/widgets/notification_item_card.dart';
import 'package:qurafy_app/l10n/generated/app_localizations.dart';

/// Membangun kartu di dalam tema aplikasi, karena kartunya membaca warna dan
/// tipografi dari `ThemeExtension` — tanpa itu `context.colors` melempar.
Future<void> _pumpCard(
  WidgetTester tester,
  NotificationItem item, {
  DateTime? now,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: QurafyTheme.light,
      home: Scaffold(body: NotificationItemCard(item: item, now: now)),
    ),
  );
}

NotificationItem _item({required DateTime createdAt, bool isRead = false}) {
  return NotificationItem(
    id: 'n-1',
    category: NotificationCategory.reminder,
    kind: 'daily',
    title: 'Target Hari Ini',
    body: 'Al-Baqarah 1 -> 10',
    createdAt: createdAt,
    isRead: isRead,
    payload: const {'category': 'reminder'},
  );
}

/// Tanggal lokal yang [n] hari sebelum hari ini, pada jam [hour] lokal.
///
/// Dibangun dari komponen tanggal lokal, lalu dikirim ke kartu sebagai UTC —
/// persis seperti server mengirimnya. Inilah yang membuat uji ini benar-benar
/// menguji batas zona waktu, bukan sekadar menguji selisih durasi.
DateTime _localDaysAgo(int n, {int hour = 12}) {
  final day = DateTime.now().subtract(Duration(days: n));
  return DateTime(day.year, day.month, day.day, hour).toUtc();
}

void main() {
  group('NotificationItemCard waktu relatif', () {
    testWidgets('waktu UTC yang sudah berganti hari UTC, tetapi masih hari yang '
        'sama secara lokal, tetap disebut hari ini', (tester) async {
      // Inilah regresi aslinya. Di WIB (UTC+7), pukul 01:00 tanggal 11 sama
      // dengan pukul 18:00 UTC tanggal 10. Kode lama membandingkan komponen
      // UTC `10` dengan tanggal lokal `11`, menyimpulkan selisih satu hari, dan
      // menempelkan "Kemarin" pada pemberitahuan yang baru tiga jam lalu.
      //
      // Ujinya memakai jam 01:00 lokal: satu-satunya jam ketika tanggal lokal
      // dan tanggal UTC di zona positif memang berbeda.
      // Jam acuan dikunci supaya selisihnya selalu 7 jam, di zona mana pun.
      final now = DateTime(2026, 12, 6, 8);
      final createdAt = DateTime(2026, 12, 6, 1).toUtc();
      await _pumpCard(
        tester,
        _item(createdAt: createdAt),
        now: now,
      );

      expect(find.text('Kemarin'), findsNothing);
      expect(find.textContaining('jam'), findsOneWidget);
    });

    testWidgets('selisih menit tetap disebut menit', (tester) async {
      final createdAt = DateTime.now()
          .subtract(const Duration(minutes: 5))
          .toUtc();
      await _pumpCard(tester, _item(createdAt: createdAt));

      expect(find.text('Kemarin'), findsNothing);
      expect(find.text('5 mnt lalu'), findsOneWidget);
    });

    testWidgets('hari kalender kemarin tetap disebut "Kemarin"', (
      tester,
    ) async {
      // Diambil dari tengah hari kemarin, bukan dari `now - 24 jam`: yang
      // diuji adalah pergantian tanggal kalender, bukan selisih durasi.
      await _pumpCard(tester, _item(createdAt: _localDaysAgo(1)));

      expect(find.text('Kemarin'), findsOneWidget);
    });

    testWidgets('lebih dari seminggu memakai tanggal lokal', (tester) async {
      await _pumpCard(tester, _item(createdAt: _localDaysAgo(10)));

      // Tanggal yang tampil harus tanggal lokal, bukan tanggal UTC yang bisa
      // berbeda satu hari dari kalender di tangan pembaca.
      final local = _localDaysAgo(10).toLocal();
      expect(
        find.text('${local.day}/${local.month}/${local.year}'),
        findsOneWidget,
      );
    });
  });

  group('NotificationItemCard penanda dibaca', () {
    testWidgets('belum dibaca ditandai titik merah sejajar judul', (
      tester,
    ) async {
      await _pumpCard(tester, _item(createdAt: _localDaysAgo(0)));

      final dots = tester.widgetList<Container>(find.byType(Container)).where((
        container,
      ) {
        final decoration = container.decoration;
        return decoration is BoxDecoration &&
            decoration.shape == BoxShape.circle &&
            decoration.color == QurafyColors.light.danger;
      });

      expect(dots, hasLength(1));
    });

    testWidgets('belum dibaca diberi latar accentFaint', (tester) async {
      await _pumpCard(tester, _item(createdAt: _localDaysAgo(0)));

      final tinted = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .where((box) {
            final decoration = box.decoration;
            return decoration is BoxDecoration &&
                decoration.color == QurafyColors.light.accentFaint;
          });

      expect(tinted, hasLength(1));
    });

    testWidgets('sudah dibaca tidak punya titik, latar, dan tidak diredupkan', (
      tester,
    ) async {
      await _pumpCard(tester, _item(createdAt: _localDaysAgo(0), isRead: true));

      final dots = tester.widgetList<Container>(find.byType(Container)).where((
        container,
      ) {
        final decoration = container.decoration;
        return decoration is BoxDecoration &&
            decoration.shape == BoxShape.circle &&
            decoration.color == QurafyColors.light.danger;
      });

      expect(dots, isEmpty);

      final tinted = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .where((box) {
            final decoration = box.decoration;
            return decoration is BoxDecoration &&
                decoration.color == QurafyColors.light.accentFaint;
          });

      expect(tinted, isEmpty);

      // Judulnya tetap memakai warna teks normal untuk baris terbaca (`body`),
      // bukan warna yang lebih pudar: meredupkan riwayat membuatnya terlihat
      // rusak.
      final title = tester.widget<Text>(find.text('Target Hari Ini'));
      expect(title.style!.color, QurafyColors.light.body);
    });
  });

  group('NotificationItemCard tombol aksi', () {
    Future<void> pumpExpanded(
      WidgetTester tester,
      NotificationItem item,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('id'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: QurafyTheme.light,
          home: Scaffold(
            body: NotificationItemCard(
              item: item,
              isExpanded: true,
              onAction: () {},
            ),
          ),
        ),
      );
    }

    testWidgets('rekap pekan menawarkan "Lihat Rekap"', (tester) async {
      await pumpExpanded(
        tester,
        NotificationItem(
          id: 'n-recap',
          category: NotificationCategory.recap,
          kind: 'weekly_recap',
          title: 'Rekap mingguanmu siap',
          body: 'Pekan 21 - 27 Sep 2026',
          createdAt: _localDaysAgo(0),
          payload: const {'weekStart': '2026-09-21'},
        ),
      );

      expect(find.text('Lihat Rekap'), findsOneWidget);
    });

    testWidgets('rekap tanpa weekStart tidak menampilkan tombol', (
      tester,
    ) async {
      await pumpExpanded(
        tester,
        NotificationItem(
          id: 'n-recap',
          category: NotificationCategory.recap,
          kind: 'weekly_recap',
          title: 'Rekap mingguanmu siap',
          body: 'Pekan 21 - 27 Sep 2026',
          createdAt: _localDaysAgo(0),
          payload: const {},
        ),
      );

      expect(find.text('Lihat Rekap'), findsNothing);
    });
  });
}
