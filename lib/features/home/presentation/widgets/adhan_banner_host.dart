import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/cards/qf_adhan_playing_banner.dart';
import '../../../prayer_time/domain/entities/prayer_schedule.dart';
import '../../../prayer_time/presentation/bloc/adhan_bloc.dart';
import '../../../prayer_time/presentation/bloc/adhan_event.dart';
import '../../../prayer_time/presentation/bloc/adhan_state.dart';
import 'animated_top_banner_host.dart';

/// Menyisipkan banner adzan di atas dashboard tanpa membungkus isi halaman
/// dengan [AdhanBloc].
///
/// [child] dibangun pemanggil dan tidak ikut dibangun ulang saat status adzan
/// berubah; hanya slot banner yang dihitung lagi.
class AdhanBannerHost extends StatelessWidget {
  final Widget child;

  const AdhanBannerHost({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AdhanBloc, AdhanState>(
      buildWhen: (previous, current) =>
          previous.playingPrayer != current.playingPrayer,
      builder: (context, state) {
        final prayer = state.playingPrayer;
        return AnimatedTopBannerHost(
          visible: prayer != null,
          banner: prayer == null
              ? const SizedBox.shrink()
              : QfAdhanPlayingBanner(
                  prayerName: PrayerSchedule.getPrayerName(prayer),
                  onStop: () =>
                      context.read<AdhanBloc>().add(const AdhanStopRequested()),
                ),
          child: child,
        );
      },
    );
  }
}
