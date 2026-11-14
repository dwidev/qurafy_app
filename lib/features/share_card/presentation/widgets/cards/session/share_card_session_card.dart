import 'package:flutter/material.dart';

import '../../../share_card_data.dart';
import 'share_card_session_lajur_card.dart';
import 'share_card_session_hilal_card.dart';
import 'share_card_session_lapis_card.dart';
import 'share_card_session_malam_card.dart';
import 'share_card_session_meterai_card.dart';
import 'share_card_session_ornamen_card.dart';
import 'share_card_session_pita_card.dart';
import 'share_card_session_ringkas_card.dart';
import 'share_card_session_sahifah_card.dart';
import 'share_card_session_sinar_card.dart';
import 'share_card_session_sorot_card.dart';
import 'share_card_session_tengah_card.dart';

/// Pemilih susunan kartu tilawah: satu tempat untuk memetakan gaya ke widget.
///
/// Tiap susunan tetap punya file sendiri; kelas ini hanya meneruskan data agar
/// pemanggil tidak perlu tahu daftar gayanya.
class ShareCardSessionCard extends StatelessWidget {
  final ShareCardSessionData data;
  final ShareCardSessionStyle style;
  final bool darkBackdrop;
  final bool hasGradient;
  final bool transparent;

  const ShareCardSessionCard({
    super.key,
    required this.data,
    required this.style,
    required this.darkBackdrop,
    required this.hasGradient,
    this.transparent = false,
  });

  @override
  Widget build(BuildContext context) => switch (style) {
    ShareCardSessionStyle.ringkas => ShareCardSessionRingkasCard(
      data: data,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    ),
    ShareCardSessionStyle.sorot => ShareCardSessionSorotCard(
      data: data,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    ),
    ShareCardSessionStyle.lajur => ShareCardSessionLajurCard(
      data: data,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    ),
    ShareCardSessionStyle.pita => ShareCardSessionPitaCard(
      data: data,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
      transparent: transparent,
    ),
    ShareCardSessionStyle.lapis => ShareCardSessionLapisCard(
      data: data,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    ),
    ShareCardSessionStyle.tengah => ShareCardSessionTengahCard(
      data: data,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    ),
    ShareCardSessionStyle.malam => ShareCardSessionMalamCard(
      data: data,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
      transparent: transparent,
    ),
    ShareCardSessionStyle.ornamen => ShareCardSessionOrnamenCard(
      data: data,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    ),
    ShareCardSessionStyle.meterai => ShareCardSessionMeteraiCard(
      data: data,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    ),
    ShareCardSessionStyle.hilal => ShareCardSessionHilalCard(
      data: data,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
      transparent: transparent,
    ),
    ShareCardSessionStyle.sinar => ShareCardSessionSinarCard(
      data: data,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
      transparent: transparent,
    ),
    ShareCardSessionStyle.sahifah => ShareCardSessionSahifahCard(
      data: data,
      darkBackdrop: darkBackdrop,
      hasGradient: hasGradient,
    ),
  };
}
