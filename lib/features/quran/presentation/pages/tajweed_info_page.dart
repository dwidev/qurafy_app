import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/cards/qf_form_card.dart';
import '../../../../core/widgets/reader/qf_tajweed_text.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/utils/tajweed_parser.dart';

/// Panduan warna tajwid, disusun per keluarga hukum bacaan.
///
/// Seperti halaman referensi, isinya mengalir sebagai teks dan contoh, bukan
/// deretan kartu. Satu hukum boleh berbagi warna dengan hukum lain, dan
/// semua jenis mad dikumpulkan dalam satu bagian.
class TajweedInfoPage extends StatelessWidget {
  static const String path = '/tajweed';

  const TajweedInfoPage({super.key});

  List<_TajweedSection> _buildSections(AppLocalizations l10n) => [
    _TajweedSection(
      title: l10n.quranTajweedSectionNunSukunTitle,
      note: l10n.quranTajweedSectionNunSukunNote,
      rules: [
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleIdghamBighunnahName,
          rule: TajweedRule.idghamBighunnah,
          description: l10n.quranTajweedRuleIdghamBighunnahDesc,
          example: 'مَ<rule class=idgham_ghunnah>ن يَ</rule>عْمَلْ',
        ),
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleIdghamBilaghunnahName,
          rule: TajweedRule.idghamBilaghunnah,
          description: l10n.quranTajweedRuleIdghamBilaghunnahDesc,
          example: 'مِ<rule class=idgham_wo_ghunnah>ن رَّ</rule>بِّهِمْ',
        ),
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleIqlabName,
          rule: TajweedRule.iqlab,
          description: l10n.quranTajweedRuleIqlabDesc,
          example: 'مِ<rule class=iqlab>نْ بَ</rule>عْدِ',
        ),
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleIkhfaName,
          rule: TajweedRule.ikhfa,
          description: l10n.quranTajweedRuleIkhfaDesc,
          example: 'مِ<rule class=ikhafa>ن قَ</rule>بْلِ',
        ),
      ],
    ),
    _TajweedSection(
      title: l10n.quranTajweedSectionMimSukunTitle,
      note: l10n.quranTajweedSectionMimSukunNote,
      rules: [
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleIdghamMimiName,
          rule: TajweedRule.idghamBighunnah,
          description: l10n.quranTajweedRuleIdghamMimiDesc,
          example: 'لَهُ<rule class=idgham_shafawi>م مّ</rule>َا',
        ),
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleIkhfaSyafawiName,
          rule: TajweedRule.ikhfa,
          description: l10n.quranTajweedRuleIkhfaSyafawiDesc,
          example: 'تَرْمِيهِ<rule class=ikhafa_shafawi>م ب</rule>ِحِجَارَةٍ',
        ),
      ],
    ),
    _TajweedSection(
      title: l10n.quranTajweedSectionGhunnahTitle,
      rules: [
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleGhunnahName,
          rule: TajweedRule.ghunnah,
          description: l10n.quranTajweedRuleGhunnahDesc,
          example: 'إِ<rule class=ghunnah>نَّ</rule> ٱللَّهَ',
        ),
      ],
    ),
    _TajweedSection(
      title: l10n.quranTajweedSectionMadTitle,
      note: l10n.quranTajweedSectionMadNote,
      rules: [
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleMadTabiiName,
          rule: TajweedRule.madd,
          description: l10n.quranTajweedRuleMadTabiiDesc,
          example: 'قَ<rule class=madda_normal>ا</rule>لَ',
        ),
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleMadWajibName,
          rule: TajweedRule.maddWajib,
          description: l10n.quranTajweedRuleMadWajibDesc,
          example: 'جَ<rule class=madda_obligatory>آ</rule>ءَ',
        ),
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleMadJaizName,
          rule: TajweedRule.madd,
          description: l10n.quranTajweedRuleMadJaizDesc,
          example: 'هَ<rule class=madda_permissible>ا</rule> أَنتُمْ',
        ),
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleMadLazimName,
          rule: TajweedRule.maddLazim,
          description: l10n.quranTajweedRuleMadLazimDesc,
          example: 'وَلَا ٱلضَّ<rule class=madda_necessary>آ</rule>لِّينَ',
        ),
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleMadSilahName,
          rule: TajweedRule.madd,
          description: l10n.quranTajweedRuleMadSilahDesc,
          example: 'رَبِّهِ<rule class=madda_permissible>ۦ</rule>',
        ),
      ],
    ),
    _TajweedSection(
      title: l10n.quranTajweedSectionQalqalahTitle,
      note: l10n.quranTajweedSectionQalqalahNote,
      rules: [
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleQalqalahSughraName,
          rule: TajweedRule.qalqalah,
          description: l10n.quranTajweedRuleQalqalahSughraDesc,
          example: 'يَ<rule class=qalaqah>قْ</rule>طَعُونَ',
        ),
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleQalqalahKubraName,
          rule: TajweedRule.qalqalah,
          description: l10n.quranTajweedRuleQalqalahKubraDesc,
          example: 'أَحَ<rule class=qalaqah>د</rule>',
        ),
      ],
    ),
    _TajweedSection(
      title: l10n.quranTajweedSectionSilentTitle,
      rules: [
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleHamWaslName,
          rule: TajweedRule.silent,
          description: l10n.quranTajweedRuleHamWaslDesc,
          example: '<rule class=ham_wasl>ٱ</rule>لْحَمْدُ لِلَّهِ',
        ),
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleLamSyamsiyahName,
          rule: TajweedRule.silent,
          description: l10n.quranTajweedRuleLamSyamsiyahDesc,
          example: 'وَ<rule class=laam_shamsiyah>ل</rule>شَّمْسِ',
        ),
        _TajweedRuleInfo(
          name: l10n.quranTajweedRuleSilentLetterName,
          rule: TajweedRule.silent,
          description: l10n.quranTajweedRuleSilentLetterDesc,
          example: 'ٱلصَّلَ<rule class=slnt>و</rule>ٰةَ وَٱلزَّكَ<rule class=slnt>و</rule>ٰةَ',
        ),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = context.l10n;
    final sections = _buildSections(l10n);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: l10n.quranTajweedBackTooltip,
        ),
        titleSpacing: 0,
        title: Text(
          l10n.quranTajweedAppBarTitle,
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
            l10n.quranTajweedHeading,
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
            l10n.quranTajweedIntro,
            style: typography.body.copyWith(
              color: colors.muted,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
          const SizedBox(height: QurafySpacing.space5),
          QfFormCard(
            title: l10n.quranTajweedDalilTitle,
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
                l10n.quranTajweedDalilTranslation,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 2.0),
              Text(
                l10n.quranTajweedDalilRef,
                style: typography.caption.copyWith(
                  color: colors.faint,
                  fontSize: 11.5,
                ),
              ),
              const QfCardDivider(),
              Text(
                l10n.quranTajweedDisclaimerLearn,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 6.0),
              Text(
                l10n.quranTajweedDisclaimerReport,
                style: typography.caption.copyWith(
                  color: colors.muted,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: QurafySpacing.space4),
          for (final section in sections) ...[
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
