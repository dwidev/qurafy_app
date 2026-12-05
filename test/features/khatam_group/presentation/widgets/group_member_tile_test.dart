import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qurafy_app/core/design_system/theme.dart';
import 'package:qurafy_app/core/widgets/qf_progress_bar.dart';
import 'package:qurafy_app/features/khatam_group/domain/entities/khatam_group_member.dart';
import 'package:qurafy_app/features/khatam_group/presentation/widgets/group_member_tile.dart';

import '../../../../support/localized_test_app.dart';

KhatamGroupMember _member({
  bool isHost = false,
  bool isMe = false,
  bool hasConsent = true,
  int? progressPercent = 46,
}) => KhatamGroupMember(
  id: 'm-1',
  name: 'Fajar',
  isHost: isHost,
  isMe: isMe,
  hasConsent: hasConsent,
  progressPercent: progressPercent,
);

Widget _wrap(Widget child) =>
    localizedTestApp(Scaffold(body: child), theme: QurafyTheme.light);

void main() {
  // Inti permintaan: host dapat melihat progres anggota, tak lagi terblur.
  testWidgets('host melihat angka progres (tanpa blur)', (tester) async {
    await tester.pumpWidget(
      _wrap(
        GroupMemberTile(
          member: _member(hasConsent: false, progressPercent: 46),
          viewerIsHost: true,
        ),
      ),
    );

    expect(find.text('46%'), findsOneWidget);
    expect(find.byType(ImageFiltered), findsNothing);
  });

  testWidgets('non-host + tanpa consent → terblur "Tersembunyi"', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        GroupMemberTile(
          member: _member(hasConsent: false, progressPercent: 46),
          viewerIsHost: false,
        ),
      ),
    );

    expect(find.byType(ImageFiltered), findsOneWidget);
    // Angka asli tak pernah tampil bagi non-host — hanya placeholder terblur.
    expect(find.text('46%'), findsNothing);
  });

  // Consent menyembunyikan progres dari ORANG LAIN, bukan dari diri sendiri.
  testWidgets('diri sendiri tanpa consent → tetap angka, tak blur', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        GroupMemberTile(
          member: _member(isMe: true, hasConsent: false, progressPercent: 33),
          viewerIsHost: false,
        ),
      ),
    );

    expect(find.text('33%'), findsOneWidget);
    expect(find.byType(ImageFiltered), findsNothing);
  });

  testWidgets('non-host + consent → angka tampil jelas', (tester) async {
    await tester.pumpWidget(
      _wrap(
        GroupMemberTile(
          member: _member(hasConsent: true, progressPercent: 72),
          viewerIsHost: false,
        ),
      ),
    );

    expect(find.text('72%'), findsOneWidget);
    expect(find.byType(ImageFiltered), findsNothing);
  });

  // Server kadang tak mengirim angka. Untuk host itu bukan alasan memblur —
  // tampilkan 0% saja.
  testWidgets('host + angka null dari server → tampil 0%, tanpa blur', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        GroupMemberTile(
          member: _member(hasConsent: false, progressPercent: null),
          viewerIsHost: true,
        ),
      ),
    );

    expect(find.text('0%'), findsOneWidget);
    expect(find.byType(ImageFiltered), findsNothing);
  });

  testWidgets('baris pemanggil sendiri → badge "Kamu"', (tester) async {
    await tester.pumpWidget(
      _wrap(
        GroupMemberTile(
          member: _member(isMe: true, hasConsent: true, progressPercent: 50),
          viewerIsHost: false,
        ),
      ),
    );

    expect(find.text('Kamu'), findsOneWidget);
  });

  testWidgets('baris anggota lain → tanpa badge "Kamu"', (tester) async {
    await tester.pumpWidget(
      _wrap(
        GroupMemberTile(
          member: _member(isMe: false, hasConsent: true, progressPercent: 50),
          viewerIsHost: true,
        ),
      ),
    );

    expect(find.text('Kamu'), findsNothing);
  });

  testWidgets('progress bar kecil tampil saat progres terlihat', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        GroupMemberTile(
          member: _member(isMe: true, hasConsent: true, progressPercent: 60),
          viewerIsHost: false,
        ),
      ),
    );

    final bar = tester.widget<QfProgressBar>(find.byType(QfProgressBar));
    expect(bar.value, closeTo(0.6, 0.001));
  });
}
