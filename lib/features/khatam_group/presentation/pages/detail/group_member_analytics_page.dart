import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../../core/data/quran_data.dart';
import '../../../../../core/design_system/spacing.dart';
import '../../../../../core/extensions/context_extension.dart';
import '../../../domain/entities/khatam_group_analytics.dart';
import '../../../domain/entities/khatam_group_member.dart';
import '../../bloc/member_analytics/group_member_analytics_bloc.dart';
import '../../l10n/khatam_group_labels.dart';
import '../../widgets/group_member_analytics_skeleton.dart';

/// Layar **rincian bacaan satu anggota** (`GET /groups/{id}/analytics/relay/{userId}`).
///
/// Dibuka saat kartu anggota di-tap pada layar Analitik grup (§3.20.14).
/// Merinci porsi (relay slots) yang dipegang satu anggota — bukan seluruh papan.
///
/// Gerbang consent sama dengan analitik grup: anggota biasa melihat
/// "Progres disembunyikan" bila target tanpa consent; host & diri sendiri
/// melihat angka apa adanya.
class GroupMemberAnalyticsPage extends StatelessWidget {
  final String groupId;
  final String userId;

  /// Nama anggota, dioper pemanggil lewat rute (untuk kepala halaman sebelum
  /// payload dimuat). `null` = tampilkan placeholder.
  final String? memberName;

  /// Apakah pemanggil host grup — menentukan gerbang consent.
  final bool viewerIsHost;

  const GroupMemberAnalyticsPage({
    super.key,
    required this.groupId,
    required this.userId,
    this.memberName,
    this.viewerIsHost = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => GetIt.I<GroupMemberAnalyticsBloc>(
        param1: GroupMemberAnalyticsParams(groupId: groupId, userId: userId),
      )..add(const LoadMemberAnalytics()),
      child: _MemberAnalyticsView(
        memberName: memberName,
        viewerIsHost: viewerIsHost,
      ),
    );
  }
}

class _MemberAnalyticsView extends StatelessWidget {
  final String? memberName;
  final bool viewerIsHost;

  const _MemberAnalyticsView({
    required this.memberName,
    required this.viewerIsHost,
  });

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
        leading: IconButton(
          icon: Icon(LucideIcons.chevronLeft, color: colors.ink),
          onPressed: () => context.pop(),
        ),
        title: Text(
          context.l10n.khatamGroupMemberDetail,
          style: typography.heading.copyWith(
            color: colors.ink,
            fontWeight: FontWeight.w600,
            fontSize: 18.0,
          ),
        ),
      ),
      body: BlocBuilder<GroupMemberAnalyticsBloc, GroupMemberAnalyticsState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const GroupMemberAnalyticsSkeleton();
          }

          if (state.error != null && state.analytics == null) {
            return _ErrorView(
              message: localizedKhatamGroupError(
                context.l10n,
                state.errorCode,
                state.error,
              ),
            );
          }

          final analytics = state.analytics;
          if (analytics == null) {
            return const GroupMemberAnalyticsSkeleton();
          }

          return _MemberAnalyticsBody(
            analytics: analytics,
            viewerIsHost: viewerIsHost,
          );
        },
      ),
    );
  }
}

class _MemberAnalyticsBody extends StatelessWidget {
  final KhatamMemberRelayAnalytics analytics;
  final bool viewerIsHost;

  const _MemberAnalyticsBody({
    required this.analytics,
    required this.viewerIsHost,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final member = analytics.member;
    final hidden = analytics.isHidden(viewerIsHost: viewerIsHost);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        QurafySpacing.space5,
        QurafySpacing.space2,
        QurafySpacing.space5,
        QurafySpacing.space8,
      ),
      children: [
        // ── Kepala: avatar + nama + tag host + subjudul ──────────────────
        Row(
          children: [
            _Avatar(member: member, hidden: hidden),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          member.isMe
                              ? context.l10n.khatamGroupYou
                              : member.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.heading.copyWith(
                            color: colors.ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 20.0,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      if (member.isHost) ...[
                        const SizedBox(width: 6.0),
                        _HostTag(),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3.0),
                  Text(
                    hidden
                        ? context.l10n.khatamGroupProgressHidden
                        : _subtitle(context.l10n, analytics),
                    style: typography.caption.copyWith(
                      color: hidden ? colors.faint : colors.muted,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: QurafySpacing.space4),

        // ── Angka ringkas: porsi tuntas, diambil, ayat dibaca ────────────
        if (hidden)
          _HiddenNotice()
        else ...[
          _StatsRow(analytics: analytics),
          const SizedBox(height: QurafySpacing.space5),
          _SectionTitle(title: context.l10n.khatamGroupReadings),
          const SizedBox(height: QurafySpacing.space3),
          if (analytics.readings.isEmpty)
            Text(
              context.l10n.khatamGroupNoReadings,
              style: typography.caption.copyWith(
                color: colors.faint,
                fontSize: 12.5,
              ),
            )
          else
            for (final reading in analytics.readings)
              _ReadingTile(reading: reading),
        ],
      ],
    );
  }

  String _subtitle(AppLocalizations l10n, KhatamMemberRelayAnalytics a) {
    if (a.readings.isEmpty) return l10n.khatamGroupNoReadings;
    return l10n.khatamGroupMemberSummary(
      a.portionsDone,
      a.readings.length,
      a.versesRead,
    );
  }
}

/// Avatar inisial anggota.
class _Avatar extends StatelessWidget {
  final KhatamGroupMember member;
  final bool hidden;

  const _Avatar({required this.member, required this.hidden});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      width: 48.0,
      height: 48.0,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: member.isMe ? colors.accentSoft : colors.edgeSoft,
        shape: BoxShape.circle,
      ),
      child: hidden
          ? Icon(LucideIcons.eyeOff, size: 18.0, color: colors.faint)
          : Text(
              member.initials,
              style: typography.caption.copyWith(
                color: member.isMe ? colors.accent : colors.muted,
                fontWeight: FontWeight.w700,
                fontSize: 16.0,
              ),
            ),
    );
  }
}

/// Penanda kecil "Host".
class _HostTag extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: colors.edgeSoft,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
      ),
      child: Text(
        context.l10n.khatamGroupHost,
        style: typography.caption.copyWith(
          color: colors.muted,
          fontWeight: FontWeight.w500,
          fontSize: 10.5,
        ),
      ),
    );
  }
}

/// Baris tiga angka ringkas.
class _StatsRow extends StatelessWidget {
  final KhatamMemberRelayAnalytics analytics;

  const _StatsRow({required this.analytics});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Stat(
            icon: LucideIcons.checkCheck,
            value: '${analytics.portionsDone}',
            label: context.l10n.khatamGroupStatPortionsDone,
          ),
        ),
        Expanded(
          child: _Stat(
            icon: LucideIcons.hand,
            value: '${analytics.portionsTaken}',
            label: context.l10n.khatamGroupStatPortionsTaken,
          ),
        ),
        Expanded(
          child: _Stat(
            icon: LucideIcons.bookOpen,
            value: '${analytics.versesRead}',
            label: context.l10n.khatamGroupStatVersesRead,
          ),
        ),
      ],
    );
  }
}

/// Satu stat ringkas.
class _Stat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _Stat({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15.0, color: colors.muted),
        const SizedBox(height: 6.0),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.heading.copyWith(
                  color: colors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 20.0,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 1.0),
        Text(
          label,
          style: typography.caption.copyWith(
            color: colors.muted,
            fontSize: 11.0,
          ),
        ),
      ],
    );
  }
}

/// Judul seksi kecil.
class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Text(
      title,
      style: typography.body.copyWith(
        color: colors.ink,
        fontWeight: FontWeight.w600,
        fontSize: 14.5,
      ),
    );
  }
}

/// Kartu satu bacaan.
class _ReadingTile extends StatelessWidget {
  final KhatamReadingDetail reading;

  const _ReadingTile({required this.reading});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final status = _statusStyle(context.l10n, reading.status, colors);
    final arabic = _surahArabic(reading.start?.surah);
    final meta = _metaLine(context.l10n, reading);

    return Container(
      margin: const EdgeInsets.only(bottom: QurafySpacing.space2),
      padding: const EdgeInsets.all(QurafySpacing.space3),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(QurafySpacing.radiusLg),
        border: Border.all(color: colors.edgeSoft, width: 1.0),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2.0),
            child: Container(
              width: 22.0,
              height: 22.0,
              decoration: BoxDecoration(
                color: status.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(QurafySpacing.radiusMd),
              ),
              child: Icon(
                _statusIcon(reading.status),
                size: 13.0,
                color: status.color == colors.edge
                    ? colors.muted
                    : status.color,
              ),
            ),
          ),
          const SizedBox(width: QurafySpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        reading.verseRange,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.copyWith(
                          color: colors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 13.0,
                        ),
                      ),
                    ),
                    if (arabic != null) ...[
                      const SizedBox(width: 8.0),
                      Text(
                        arabic,
                        textDirection: TextDirection.rtl,
                        style: typography.arabic.copyWith(
                          color: colors.muted,
                          fontSize: 13.5,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3.0),
                Row(
                  children: [
                    _StatusPill(label: status.label, color: status.color),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(width: 8.0),
                      Expanded(
                        child: Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.caption.copyWith(
                            color: colors.faint,
                            fontSize: 11.0,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _metaLine(AppLocalizations l10n, KhatamReadingDetail r) {
    final parts = <String>[];
    if (r.verseCount != null) {
      parts.add(l10n.coreVerseCountLabel(r.verseCount!));
    }
    if (r.page != null) parts.add(l10n.khatamGroupPageShort(r.page!));
    if (r.juz != null) parts.add(l10n.khatamGroupJuz(r.juz!));
    if (r.timeRange.isNotEmpty) parts.add(r.timeRange);
    parts.add(khatamGroupRelativeDay(l10n, r.date));
    return parts.join(' · ');
  }
}

/// Pil status bacaan kecil.
class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(QurafySpacing.radiusSm),
      ),
      child: Text(
        label,
        style: typography.caption.copyWith(
          color: color == colors.edge ? colors.muted : color,
          fontWeight: FontWeight.w700,
          fontSize: 9.5,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

/// Pesan "Progres disembunyikan".
class _HiddenNotice extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Row(
      children: [
        Icon(LucideIcons.eyeOff, size: 16.0, color: colors.faint),
        const SizedBox(width: QurafySpacing.space2),
        Expanded(
          child: Text(
            context.l10n.khatamGroupMemberProgressHidden,
            style: typography.caption.copyWith(
              color: colors.muted,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

/// Pesan galat saat gagal memuat.
class _ErrorView extends StatelessWidget {
  final String message;

  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(QurafySpacing.space5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.alertCircle, size: 28.0, color: colors.faint),
            const SizedBox(height: QurafySpacing.space3),
            Text(
              message,
              textAlign: TextAlign.center,
              style: typography.caption.copyWith(
                color: colors.muted,
                fontSize: 13.0,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Warna & label untuk status bacaan.
({Color color, String label}) _statusStyle(
  AppLocalizations l10n,
  KhatamReadingStatus status,
  QurafyColors colors,
) {
  final label = status.localizedLabel(l10n);
  switch (status) {
    case KhatamReadingStatus.done:
      return (color: colors.accent, label: label);
    case KhatamReadingStatus.taken:
      return (color: colors.accent.withValues(alpha: 0.6), label: label);
    case KhatamReadingStatus.scheduled:
      return (color: colors.edge, label: label);
    case KhatamReadingStatus.missed:
      return (color: colors.faint, label: label);
  }
}

/// Ikon kecil per status bacaan.
IconData _statusIcon(KhatamReadingStatus status) {
  switch (status) {
    case KhatamReadingStatus.done:
      return LucideIcons.checkCheck;
    case KhatamReadingStatus.taken:
      return LucideIcons.loader;
    case KhatamReadingStatus.scheduled:
      return LucideIcons.calendarClock;
    case KhatamReadingStatus.missed:
      return LucideIcons.minus;
  }
}

/// Nama surah Arab dari nomor surah, bila valid.
String? _surahArabic(int? surah) {
  if (surah == null || surah < 1 || surah > quranSurahs.length) return null;
  return quranSurahs[surah - 1].arabicName;
}
