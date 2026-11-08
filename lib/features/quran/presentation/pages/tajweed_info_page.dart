import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_form_card.dart';
import '../../../../core/widgets/reader/qf_tajweed_text.dart';
import '../../domain/utils/tajweed_parser.dart';

/// Panduan warna tajwid, disusun per keluarga hukum bacaan.
///
/// Seperti halaman referensi, isinya mengalir sebagai teks dan contoh, bukan
/// deretan kartu. Satu hukum boleh berbagi warna dengan hukum lain, dan
/// semua jenis mad dikumpulkan dalam satu bagian.
class TajweedInfoPage extends StatelessWidget {
  static const String path = '/tajweed';

  const TajweedInfoPage({super.key});

  static const List<_TajweedSection> _sections = [
    _TajweedSection(
      title: 'Nun sukun dan tanwin',
      note:
          'Hukum berlaku saat nun sukun atau tanwin bertemu huruf berikutnya.',
      rules: [
        _TajweedRuleInfo(
          name: 'Idgham bighunnah',
          rule: TajweedRule.idghamBighunnah,
          description:
              'Bertemu ya, nun, mim, atau wau. Dilebur dengan dengung '
              'sekitar dua harakat.',
          example: 'مَ<rule class=idgham_ghunnah>ن يَ</rule>عْمَلْ',
        ),
        _TajweedRuleInfo(
          name: 'Idgham bilaghunnah',
          rule: TajweedRule.idghamBilaghunnah,
          description: 'Bertemu lam atau ra. Dilebur tanpa dengung.',
          example: 'مِ<rule class=idgham_wo_ghunnah>ن رَّ</rule>بِّهِمْ',
        ),
        _TajweedRuleInfo(
          name: 'Iqlab',
          rule: TajweedRule.iqlab,
          description:
              'Bertemu ba. Bunyi nun berubah menjadi mim dan dibaca '
              'dengan dengung.',
          example: 'مِ<rule class=iqlab>نْ بَ</rule>عْدِ',
        ),
        _TajweedRuleInfo(
          name: 'Ikhfa',
          rule: TajweedRule.ikhfa,
          description:
              'Bertemu salah satu huruf ikhfa. Dibaca samar dengan '
              'dengung.',
          example: 'مِ<rule class=ikhafa>ن قَ</rule>بْلِ',
        ),
      ],
    ),
    _TajweedSection(
      title: 'Mim sukun',
      note: 'Hukum berlaku saat mim sukun bertemu huruf berikutnya.',
      rules: [
        _TajweedRuleInfo(
          name: 'Idgham mimi',
          rule: TajweedRule.idghamBighunnah,
          description: 'Bertemu mim. Dilebur dengan dengung.',
          example: 'لَهُ<rule class=idgham_shafawi>م مّ</rule>َا',
        ),
        _TajweedRuleInfo(
          name: 'Ikhfa syafawi',
          rule: TajweedRule.ikhfa,
          description: 'Bertemu ba. Dibaca samar dengan dengung.',
          example: 'تَرْمِيهِ<rule class=ikhafa_shafawi>م ب</rule>ِحِجَارَةٍ',
        ),
      ],
    ),
    _TajweedSection(
      title: 'Ghunnah',
      rules: [
        _TajweedRuleInfo(
          name: 'Ghunnah musyaddadah',
          rule: TajweedRule.ghunnah,
          description:
              'Nun atau mim bertasydid. Dengung ditahan sekitar dua '
              'harakat.',
          example: 'إِ<rule class=ghunnah>نَّ</rule> ٱللَّهَ',
        ),
      ],
    ),
    _TajweedSection(
      title: 'Mad',
      note:
          'Panjang bacaan dihitung dalam harakat. Warna berbeda menandai '
          'jenis mad yang berbeda.',
      rules: [
        _TajweedRuleInfo(
          name: 'Mad thabi\'i',
          rule: TajweedRule.madd,
          description:
              'Dua harakat. Huruf mad tidak bertemu hamzah atau sukun.',
          example: 'قَ<rule class=madda_normal>ا</rule>لَ',
        ),
        _TajweedRuleInfo(
          name: 'Mad wajib muttasil',
          rule: TajweedRule.maddWajib,
          description:
              'Empat sampai lima harakat. Huruf mad bertemu hamzah '
              'dalam satu kata.',
          example: 'جَ<rule class=madda_obligatory>آ</rule>ءَ',
        ),
        _TajweedRuleInfo(
          name: 'Mad jaiz munfasil',
          rule: TajweedRule.madd,
          description:
              'Dua sampai lima harakat. Huruf mad bertemu hamzah di '
              'kata berikutnya.',
          example: 'هَ<rule class=madda_permissible>ا</rule> أَنتُمْ',
        ),
        _TajweedRuleInfo(
          name: 'Mad lazim',
          rule: TajweedRule.maddLazim,
          description:
              'Enam harakat. Diikuti sukun atau tasydid dalam satu kata.',
          example: 'وَلَا ٱلضَّ<rule class=madda_necessary>آ</rule>لِّينَ',
        ),
        _TajweedRuleInfo(
          name: 'Mad silah',
          rule: TajweedRule.madd,
          description:
              'Dua harakat saat ha dhamir disambung dengan kata '
              'berikutnya.',
          example: 'رَبِّهِ<rule class=madda_permissible>ۦ</rule>',
        ),
      ],
    ),
    _TajweedSection(
      title: 'Qalqalah',
      note: 'Huruf qaf, tha, ba, jim, dan dal dibaca memantul.',
      rules: [
        _TajweedRuleInfo(
          name: 'Qalqalah sughra',
          rule: TajweedRule.qalqalah,
          description: 'Huruf qalqalah bersukun asli. Pantulan ringan.',
          example: 'يَ<rule class=qalaqah>قْ</rule>طَعُونَ',
        ),
        _TajweedRuleInfo(
          name: 'Qalqalah kubra',
          rule: TajweedRule.qalqalah,
          description:
              'Huruf qalqalah di akhir kata saat waqaf. Pantulan '
              'lebih kuat.',
          example: 'أَحَ<rule class=qalaqah>د</rule>',
        ),
      ],
    ),
    _TajweedSection(
      title: 'Huruf yang tidak dibaca',
      rules: [
        _TajweedRuleInfo(
          name: 'Ham wasl',
          rule: TajweedRule.silent,
          description:
              'Alif penghubung. Dibaca saat memulai, gugur saat '
              'disambung.',
          example: '<rule class=ham_wasl>ٱ</rule>لْحَمْدُ لِلَّهِ',
        ),
        _TajweedRuleInfo(
          name: 'Lam syamsiyah',
          rule: TajweedRule.silent,
          description:
              'Lam tidak dilafalkan, huruf setelahnya dibaca bertasydid.',
          example: 'وَ<rule class=laam_shamsiyah>ل</rule>شَّمْسِ',
        ),
        _TajweedRuleInfo(
          name: 'Huruf diam',
          rule: TajweedRule.silent,
          description: 'Ditulis, tetapi tidak dilafalkan.',
          example: 'ٱلصَّلَ<rule class=slnt>و</rule>ٰةَ وَٱلزَّكَ<rule class=slnt>و</rule>ٰةَ',
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Kembali',
        ),
        titleSpacing: 0,
        title: Text(
          'Panduan tajwid',
          style: typography.heading.copyWith(
            fontWeight: FontWeight.w500,
            fontSize: 18.0,
            color: colors.ink,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space5,
          QurafySpacing.space2,
          QurafySpacing.space5,
          QurafySpacing.space8,
        ),
        children: [
          Text(
            'Warna tajwid',
            style: typography.heading.copyWith(
              color: colors.ink,
              fontSize: 22.0,
              fontWeight: FontWeight.w600,
              height: 1.25,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            'Warna menandai hukum bacaan pada teks ayat. Satu warna bisa '
            'dipakai beberapa hukum, seperti pada kode warna mushaf.',
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space5),
          QfFormCard(
            title: 'Dalil tartil',
            children: [
              Text(
                'وَرَتِّلِ الْقُرْآنَ تَرْتِيلًا',
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                style: QurafyTypography.getArabicTextStyle(
                  fontFamilyKey: 'scheherazade',
                  fontSize: 26.0,
                  color: colors.ink,
                ),
              ),
              const SizedBox(height: 4.0),
              Text(
                'Dan bacalah Al-Qur\'an dengan tartil.',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 2.0),
              Text(
                'QS. Al-Muzzammil: 4',
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 11.5,
                ),
              ),
              const QfCardDivider(),
              Text(
                'Penjelasan ini ringkas. Untuk bacaan yang benar, tetap '
                'belajar tajwid dengan guru atau kitab tajwid.',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 6.0),
              Text(
                'Sistem bisa salah. Hubungi tim jika menemukan kesalahan.',
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          for (final section in _sections) ...[
            _SectionCard(section: section),
            const SizedBox(height: QurafySpacing.space4),
          ],
        ],
      ),
    );
  }
}

class _TajweedSection {
  final String title;
  final String? note;
  final List<_TajweedRuleInfo> rules;

  const _TajweedSection({required this.title, this.note, required this.rules});
}

class _TajweedRuleInfo {
  final String name;
  final TajweedRule rule;
  final String description;
  final String example;

  const _TajweedRuleInfo({
    required this.name,
    required this.rule,
    required this.description,
    required this.example,
  });
}

class _SectionCard extends StatelessWidget {
  final _TajweedSection section;

  const _SectionCard({required this.section});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return QfFormCard(
      title: section.title,
      children: [
        if (section.note != null) ...[
          Text(
            section.note!,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.0,
              height: 1.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space2),
        ],
        for (var i = 0; i < section.rules.length; i++) ...[
          if (i > 0) const QfCardDivider(),
          _RuleBlock(rule: section.rules[i]),
        ],
      ],
    );
  }
}

class _RuleBlock extends StatelessWidget {
  final _TajweedRuleInfo rule;

  const _RuleBlock({required this.rule});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final accentColor = tajweedColorFor(
      rule.rule,
      colors: colors,
      tajweedColors: context.tajweedColors,
    );

    return Padding(
      padding: const EdgeInsets.only(top: QurafySpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 9.0,
                height: 9.0,
                decoration: BoxDecoration(
                  color: accentColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: QurafySpacing.space2),
              Expanded(
                child: Text(
                  rule.name,
                  style: typography.label.copyWith(
                    color: colors.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4.0),
          Padding(
            padding: const EdgeInsets.only(left: 17.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  rule.description,
                  style: typography.caption.copyWith(
                    color: colors.muted,
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 4.0),
                _TajweedExample(markup: rule.example),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Contoh bacaan berwarna. Markup rusak ditampilkan sebagai teks biasa agar
/// halaman tidak pernah memperlihatkan tag mentah.
class _TajweedExample extends StatelessWidget {
  final String markup;

  const _TajweedExample({required this.markup});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final style = QurafyTypography.getArabicTextStyle(
      fontFamilyKey: 'scheherazade',
      fontSize: 24.0,
      color: colors.ink,
    );

    try {
      final tokens = TajweedParser.normalize(TajweedParser.parse(markup));
      return Text.rich(
        TextSpan(
          children: [
            for (final token in tokens)
              TextSpan(
                text: token.text,
                style: style.copyWith(
                  color: tajweedColorFor(
                    token.rule,
                    colors: colors,
                    tajweedColors: context.tajweedColors,
                  ),
                ),
              ),
          ],
        ),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
        style: style.copyWith(height: 1.9),
      );
    } on TajweedParseException {
      return Text(
        markup,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.right,
        style: typography.arabic.copyWith(color: colors.ink),
      );
    }
  }
}
