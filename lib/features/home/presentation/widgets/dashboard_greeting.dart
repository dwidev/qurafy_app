import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/qf_skeleton.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';

/// Sapaan pengguna di header dashboard ("Assalamu'alaikum," + nama depan).
///
/// Warna teks mengikuti latar gradient di posisi ini (sekitar 60% tinggi
/// header). Sapaan dulu selalu memakai teks gelap karena menganggap area ini
/// pasti terang; ternyata di mode gelap preset Ashar/Maghrib/Isya gradasinya
/// berakhir gelap (`endColor` = `paper` #0A0A0A), sehingga teks gelap tenggelam.
/// Sekarang [onDarkBackground] menentukan pilihannya, dan nilainya dihitung dari
/// sampel gradient yang sebenarnya — lihat
/// [PrayerVisuals.greetingOnDarkBackdrop].
class DashboardGreeting extends StatelessWidget {
  /// Bila `true`, latar di posisi sapaan gelap sehingga teks memakai warna
  /// terang. Bila `false` (default), teks memakai warna gelap.
  final bool onDarkBackground;

  /// Nama pengguna masih dimuat — tampilkan kerangka untuk **nama** saja.
  ///
  /// Baris "Assalamu'alaikum," itu teks statis dan tetap tampil; hanya nama yang
  /// menunggu `AuthBloc` menyelesaikan pemulihan sesi.
  final bool isNameLoading;

  const DashboardGreeting({
    super.key,
    this.onDarkBackground = false,
    this.isNameLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    // Di latar gelap pakai putih; di latar terang pakai token gelap biasa.
    final labelColor = onDarkBackground
        ? Colors.white.withValues(alpha: 0.85)
        : colors.muted;
    final nameColor = onDarkBackground ? Colors.white : colors.ink;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.homeGreetingAssalamualaikum,
          style: typography.body.copyWith(
            color: labelColor,
            fontSize: 14.0,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 1),
        BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            final nameLoading = isNameLoading && state is! Authenticated;

            if (nameLoading) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5.0),
                child: QfShimmer(
                  baseColor: onDarkBackground
                      ? Colors.white.withValues(alpha: 0.18)
                      : null,
                  highlightColor: onDarkBackground
                      ? Colors.white.withValues(alpha: 0.38)
                      : null,
                  child: const QfSkeleton(
                    width: 132,
                    height: 24,
                    borderRadius: 8,
                  ),
                ),
              );
            }

            final name = state is Authenticated
                ? state.user.name.split(' ')[0]
                : '';
            return Text(
              name.isNotEmpty ? name : context.l10n.homeGreetingFriend,
              style: typography.fontVoice.copyWith(
                color: nameColor,
                fontSize: 28.0,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.4,
              ),
            );
          },
        ),
      ],
    );
  }
}
