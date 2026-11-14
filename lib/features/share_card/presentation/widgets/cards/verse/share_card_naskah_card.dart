import 'package:flutter/material.dart';

import '../../../../../../core/extensions/context_extension.dart';
import '../../../share_card_data.dart';
import '../../../../domain/utils/share_card_arabic_number.dart';
import '../../text/share_card_arabic_text.dart';
import '../../text/share_card_body_text.dart';
import '../../text/share_card_footer.dart';
import '../../text/share_card_surah_label.dart';

/// Kertas cetak hangat tanpa bingkai — tata letak editorial, bukan naskah
/// berbingkai. Nomor ayat besar dipakai sebagai bayangan latar, kepala kartu
/// rata kiri dengan garis tipis selebar kartu.
const Color _naskahPaper = Color(0xFFF5F0E6);
const Color _naskahInk = Color(0xFF1B1A17);
const Color _naskahMuted = Color(0xFF6B665C);
const Color _naskahFaint = Color(0xFF9A9488);

/// Gaya "naskah": halaman kertas krem dengan komposisi asimetris — tanpa
/// bingkai, tanpa roset, dan nomor ayat raksasa samar di sudut kanan bawah.
class ShareCardNaskahCard extends StatelessWidget {
  final ShareCardVerseData data;
  final ShareCardSubject subject;
  final bool transparent;
  final bool onPhoto;

  const ShareCardNaskahCard({
    super.key,
    required this.data,
    required this.subject,
    this.transparent = false,
    this.onPhoto = false,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final paper = !transparent && !onPhoto;
    final ink = onPhoto ? Colors.white : _naskahInk;
    final muted = onPhoto ? Colors.white70 : _naskahMuted;
    final faint = onPhoto ? Colors.white54 : _naskahFaint;

    return Container(
      color: paper ? _naskahPaper : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _GhostNumberPainter(
                  text: shareCardArabicNumberLabel(data.verseLabel),
                  style: typography.heading.copyWith(
                    fontSize: 176.0,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                    letterSpacing: -2.0,
                    color: ink.withValues(alpha: 0.06),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(30.0, 30.0, 30.0, 22.0),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      child: ShareCardSurahLabel(
                        subject: subject,
                        data: data,
                        style: typography.caption.copyWith(
                          fontSize: 10.0,
                          color: muted,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    Text(
                      shareCardArabicNumberLabel(
                        '${data.surahNumber}:${data.verseLabel}',
                      ),
                      style: typography.caption.copyWith(
                        fontSize: 9.0,
                        color: faint,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18.0),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ShareCardArabicText(
                        text: data.arabicText,
                        color: ink,
                        size: 22.0,
                      ),
                      const SizedBox(height: 20.0),
                      ShareCardBodyText(data: data, textColor: muted),
                    ],
                  ),
                ),
                const SizedBox(height: 18.0),
                ShareCardFooter(sourceColor: faint, brandColor: ink),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Nomor ayat raksasa sebagai bayangan latar — angka Arab-Indic seperti label
/// kepala kartu, memakai font UI (bukan font Quran) supaya bentuknya polos
/// tanpa hiasan. Digambar lewat canvas supaya tidak ikut terhitung sebagai
/// teks yang keluar kartu.
class _GhostNumberPainter extends CustomPainter {
  final String text;
  final TextStyle style;

  const _GhostNumberPainter({required this.text, required this.style});

  @override
  void paint(Canvas canvas, Size size) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(
        size.width - painter.width + 4.0,
        size.height - painter.height + 44.0,
      ),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(covariant _GhostNumberPainter oldDelegate) =>
      oldDelegate.text != text || oldDelegate.style != style;
}
