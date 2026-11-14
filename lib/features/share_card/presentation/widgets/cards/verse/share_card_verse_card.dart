import 'package:flutter/material.dart';

import '../../../share_card_data.dart';
import 'share_card_bingkai_card.dart';
import 'share_card_cahaya_card.dart';
import 'share_card_dua_nada_card.dart';
import 'share_card_geometri_card.dart';
import 'share_card_kaca_card.dart';
import 'share_card_kertas_card.dart';
import 'share_card_lajur_card.dart';
import 'share_card_malam_card.dart';
import 'share_card_mihrab_card.dart';
import 'share_card_mushaf_card.dart';
import 'share_card_naskah_card.dart';
import 'share_card_potret_card.dart';
import 'share_card_relief_card.dart';
import 'share_card_sunyi_card.dart';
import 'share_card_zamrud_card.dart';

/// Pemilih desain kartu ayat: satu tempat untuk memetakan gaya ke widget.
///
/// Tiap desain tetap punya file sendiri; kelas ini hanya meneruskan data.
class ShareCardVerseCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;
  final ShareCardStyle style;
  final ShareCardRatio ratio;
  final bool onPhoto;

  /// Tanpa latar: gaya yang menggambar latar sendiri tidak menggambarnya.
  final bool transparent;

  const ShareCardVerseCard({
    super.key,
    required this.data,
    required this.subject,
    required this.style,
    required this.ratio,
    required this.onPhoto,
    this.transparent = false,
  });

  @override
  Widget build(BuildContext context) => switch (style) {
    ShareCardStyle.kertas => ShareCardKertasCard(data: data, subject: subject),
    ShareCardStyle.zamrud => ShareCardZamrudCard(
      data: data,
      subject: subject,
      transparent: transparent,
    ),
    ShareCardStyle.mihrab => ShareCardMihrabCard(
      data: data,
      subject: subject,
      ratio: ratio,
    ),
    ShareCardStyle.mushaf => ShareCardMushafCard(
      data: data,
      subject: subject,
      onPhoto: onPhoto,
      transparent: transparent,
    ),
    ShareCardStyle.malam => ShareCardMalamCard(
      data: data,
      subject: subject,
      transparent: transparent,
    ),
    ShareCardStyle.geometri => ShareCardGeometriCard(
      data: data,
      subject: subject,
    ),
    ShareCardStyle.duaNada => ShareCardDuaNadaCard(
      data: data,
      subject: subject,
    ),
    ShareCardStyle.sunyi => ShareCardSunyiCard(data: data, subject: subject),
    ShareCardStyle.potret => ShareCardPotretCard(
      data: data,
      subject: subject,
      onPhoto: onPhoto,
    ),
    ShareCardStyle.kaca => ShareCardKacaCard(
      data: data,
      subject: subject,
      onPhoto: onPhoto,
    ),
    ShareCardStyle.lajur => ShareCardLajurCard(
      data: data,
      subject: subject,
      onPhoto: onPhoto,
    ),
    ShareCardStyle.bingkai => ShareCardBingkaiCard(
      data: data,
      subject: subject,
      onPhoto: onPhoto,
    ),
    ShareCardStyle.relief => ShareCardReliefCard(
      data: data,
      subject: subject,
      transparent: transparent,
      onPhoto: onPhoto,
    ),
    ShareCardStyle.naskah => ShareCardNaskahCard(
      data: data,
      subject: subject,
      transparent: transparent,
      onPhoto: onPhoto,
    ),
    ShareCardStyle.cahaya => ShareCardCahayaCard(
      data: data,
      subject: subject,
      transparent: transparent,
      onPhoto: onPhoto,
    ),
  };
}
