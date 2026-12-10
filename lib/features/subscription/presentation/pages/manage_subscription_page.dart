import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_identity.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_plan_surface.dart';
import '../../../../core/widgets/cards/qf_section_label.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/inputs/qf_text_field.dart';
import '../../../../core/widgets/qf_pro_badge.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../../legal/presentation/pages/legal_page.dart';
import '../../domain/entities/entitlement.dart';
import '../cubit/entitlement_cubit.dart';
import '../cubit/entitlement_state.dart';
import '../cubit/purchase_cubit.dart';
import '../cubit/purchase_state.dart';

/// Satu entri riwayat transaksi atau perubahan masa aktif langganan.
class SubscriptionHistoryEntry {
  final String title;
  final String dateLabel;
  final String sourceLabel;
  final String statusLabel;
  final String? amountLabel;
  final bool isActive;

  const SubscriptionHistoryEntry({
    required this.title,
    required this.dateLabel,
    required this.sourceLabel,
    required this.statusLabel,
    this.amountLabel,
    this.isActive = false,
  });
}

/// Layar "Kelola Langganan" bergaya editorial minimalis yang tenang.
///
/// Design Read: account subscription management screen for Quran readers, in
/// calm paper-and-ink editorial language, dial ENERGY 1 / RHYTHM 2 / MOTION 1.
///
/// Alasan keputusan desain (R-31, `docs/design-system.md` §2, §5, §7, §9.5, §11):
/// - Tanpa kotak-kotak ikon (`icon-in-box`) yang berulang di tiap baris dan
///   kartu: hierarki murni dibawa oleh skala tipografi (`22sp` nama paket vs
///   `12.5sp` keterangan), ruang kosong, dan `QfSettingsTile` polos.
/// - Pengguna Gratis melihat status `Paket Gratis` yang jujur di atas, diikuti
///   satu-satunya fokus gelap `QfPlanSurface` untuk ajakan `Buka Qurafy Pro`.
///   Pengguna Pro melihat satu kartu status `QfPlanSurface` elegan tanpa ajakan
///   upgrade (tetap tepat satu massa gelap per layar, §9.5).
/// - Aksi `Tukarkan kode` dan `Pulihkan pembelian` memakai `QfSettingsTile`
///   tanpa ikon dekoratif kiri, menyatu rapi dalam satu `QfSurfaceCard`.
/// - Riwayat langganan memakai baris teks bersih ber-divider halus, atau pesan
///   satu paragraf tenang tanpa ilustrasi/lingkaran ikon kosong saat belum ada
///   transaksi (R-27).
class ManageSubscriptionPage extends StatefulWidget {
  final List<SubscriptionHistoryEntry>? historyEntries;

  const ManageSubscriptionPage({super.key, this.historyEntries});

  @override
  State<ManageSubscriptionPage> createState() => _ManageSubscriptionPageState();
}

class _ManageSubscriptionPageState extends State<ManageSubscriptionPage> {
  bool _isRestoring = false;
  late final PurchaseCubit _purchaseCubit;

  @override
  void initState() {
    super.initState();
    _purchaseCubit = getIt<PurchaseCubit>();
  }

  @override
  void dispose() {
    _purchaseCubit.close();
    super.dispose();
  }

  /// Membuka halaman langganan Google Play. Ini satu-satunya tombol yang
  /// boleh meninggalkan aplikasi; ketukan notifikasi tetap ke layar ini.
  Future<void> _openPlaySubscriptionManagement() async {
    final uri = Uri.parse(
      'https://play.google.com/store/account/subscriptions'
      '?package=${AppIdentity.bundleId}',
    );
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Jatuh ke pesan di bawah.
    }
    if (mounted) QfSnackBar.error(context, context.l10n.errorGeneric);
  }

  Future<void> _handleRestorePurchases() async {
    if (_isRestoring) return;
    setState(() {
      _isRestoring = true;
    });

    final entitlementCubit = context.read<EntitlementCubit>();
    final language = context.read<LocaleCubit>().state.code;

    // Restore mengirim pembelian lama ke stream; cubit memverifikasinya ke
    // server. Entitlement lalu disegarkan supaya status di layar ini ikut.
    await _purchaseCubit.restore();
    final purchaseStatus = _purchaseCubit.state.status;

    await entitlementCubit.refreshNow(language: language);
    if (!mounted) return;

    setState(() {
      _isRestoring = false;
    });

    final nextState = entitlementCubit.state;
    final l10n = context.l10n;
    if (purchaseStatus == PurchaseStatus.error) {
      final message = _purchaseCubit.state.message;
      QfSnackBar.error(context, message.isEmpty ? l10n.errorGeneric : message);
      return;
    }

    if (nextState is EntitlementError) {
      QfSnackBar.error(
        context,
        nextState.message.isEmpty ? l10n.subStatusUnknown : nextState.message,
      );
      return;
    }

    if (nextState.isPro) {
      QfSnackBar.success(context, l10n.subSyncSuccess);
    } else {
      QfSnackBar.show(context, l10n.subSyncNoPro);
    }
  }

  Future<void> _openRedeemCodeSheet() async {
    final submittedCode = await _RedeemCodeBottomSheet.show(context);
    if (!mounted || submittedCode == null) return;

    // Penukaran kode belum diimplementasi server, jadi tidak ada kerja lain
    // yang boleh dipicu: bukan restore, bukan refresh entitlement.
    QfSnackBar.show(context, context.l10n.subRedeemComingSoon(submittedCode));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0.0,
        scrolledUnderElevation: 0.0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, color: colors.ink, size: 20.0),
          tooltip: l10n.subBack,
          onPressed: () => context.pop(),
        ),
        title: Text(
          l10n.subManageTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typo.heading.copyWith(
            fontSize: 18.0,
            fontWeight: FontWeight.w500,
            color: colors.ink,
            letterSpacing: -0.2,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: BlocBuilder<EntitlementCubit, EntitlementState>(
          builder: (context, state) {
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                QurafySpacing.space4,
                QurafySpacing.space3,
                QurafySpacing.space4,
                QurafySpacing.space8,
              ),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _EditorialStatusSection(
                          state: state,
                          onRetry: _handleRestorePurchases,
                        ),
                        if (!state.isPro && state is! EntitlementLoading) ...[
                          const SizedBox(height: QurafySpacing.space4),
                          _EditorialUnlockProCard(
                            onOpenProTap: () =>
                                context.push(AppRouter.subscriptionPlansPath),
                          ),
                        ],
                        const SizedBox(height: QurafySpacing.space6 + 4.0),
                        QfSectionLabel(l10n.subSectionManagement),
                        const SizedBox(height: QurafySpacing.space2),
                        _EditorialActionsCard(
                          isRestoring: _isRestoring,
                          onRedeemCodeTap: _openRedeemCodeSheet,
                          onRestorePurchasesTap: _handleRestorePurchases,
                          onManageInPlayTap:
                              defaultTargetPlatform == TargetPlatform.android
                              ? _openPlaySubscriptionManagement
                              : null,
                        ),
                        const SizedBox(height: QurafySpacing.space6 + 4.0),
                        QfSectionLabel(l10n.subSectionHistory),
                        const SizedBox(height: QurafySpacing.space2),
                        _EditorialHistorySection(
                          entries: widget.historyEntries,
                          entitlement: state.entitlementOrNull,
                        ),
                        const SizedBox(height: QurafySpacing.space6),
                        const _MinimalLegalFooter(),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Kartu status tipografis: ketika Pro aktif memakai `QfPlanSurface` sebagai
/// satu-satunya permukaan gelap layar; ketika Gratis memakai `QfSurfaceCard`
/// bersih sehingga fokus gelap diberikan pada kartu `Buka Qurafy Pro` di bawahnya.
class _EditorialStatusSection extends StatelessWidget {
  final EntitlementState state;
  final VoidCallback onRetry;

  const _EditorialStatusSection({required this.state, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final l10n = context.l10n;

    if (state is EntitlementLoading) {
      return QfSurfaceCard(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            SizedBox(
              width: 16.0,
              height: 16.0,
              child: CircularProgressIndicator(
                strokeWidth: 1.8,
                color: colors.muted,
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            Expanded(
              child: Text(
                l10n.subCheckingStatus,
                style: typo.body.copyWith(fontSize: 13.5, color: colors.muted),
              ),
            ),
          ],
        ),
      );
    }

    if (state is EntitlementError) {
      final rawMessage = (state as EntitlementError).message;
      final errorMessage = rawMessage.isEmpty
          ? l10n.subStatusUnknown
          : rawMessage;
      return QfSurfaceCard(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.subStatusLoadFailed,
              style: typo.body.copyWith(
                fontSize: 15.0,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              errorMessage,
              style: typo.caption.copyWith(
                fontSize: 12.5,
                color: colors.muted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: QurafySpacing.space3),
            QfButton(
              label: l10n.subReload,
              onPressed: onRetry,
              variant: QfButtonVariant.secondary,
              size: QfButtonSize.sm,
            ),
          ],
        ),
      );
    }

    final entitlement = state.entitlementOrNull ?? Entitlement.free;
    if (entitlement.isPro) {
      return _ActiveProStatusSurface(
        entitlement: entitlement,
        isStale: state is EntitlementStale,
      );
    }

    final isPastSub =
        entitlement.status == SubscriptionStatus.expired ||
        entitlement.status == SubscriptionStatus.refunded;
    final statusWord = switch (entitlement.status) {
      SubscriptionStatus.expired => l10n.subStatusExpired,
      SubscriptionStatus.refunded => l10n.subStatusRefunded,
      _ => l10n.subStatusActive,
    };

    final summaryLine = isPastSub && entitlement.expiresAt != null
        ? l10n.subExpiredOn(
            _formatLocalizedDate(context, entitlement.expiresAt!.toLocal()),
          )
        : l10n.subFreeSummary;

    return QfSurfaceCard(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: QurafySpacing.space2,
            runSpacing: 4.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.subCurrentPlanLabel,
                style: typo.caption.copyWith(
                  fontSize: 12.0,
                  color: colors.muted,
                ),
              ),
              _MinimalStatusDot(label: statusWord, isAccent: false),
            ],
          ),
          const SizedBox(height: 6.0),
          Text(
            l10n.subFreePlanName,
            style: typo.heading.copyWith(
              fontSize: 22.0,
              fontWeight: FontWeight.w600,
              color: colors.ink,
              letterSpacing: -0.4,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8.0),
          Text(
            summaryLine,
            style: typo.caption.copyWith(
              fontSize: 12.5,
              color: colors.muted,
              height: 1.45,
            ),
          ),
          if (state is EntitlementStale) ...[
            const SizedBox(height: 8.0),
            Text(
              l10n.subOfflineCachedNotice,
              style: typo.caption.copyWith(
                fontSize: 11.5,
                color: colors.faint,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _formatLocalizedDate(BuildContext context, DateTime dt) {
    final locale = Localizations.localeOf(context).toString();
    return DateFormat.yMMMd(locale).format(dt);
  }
}

/// Kartu status eksklusif ketika pengguna sudah berlangganan Qurafy Pro,
/// memakai `QfPlanSurface` tenang tanpa ornamen kotak ikon.
class _ActiveProStatusSurface extends StatelessWidget {
  final Entitlement entitlement;
  final bool isStale;

  const _ActiveProStatusSurface({
    required this.entitlement,
    required this.isStale,
  });

  @override
  Widget build(BuildContext context) {
    final typo = context.typography;
    final l10n = context.l10n;
    final expiry = entitlement.expiresAt;
    final statusWord = entitlement.status == SubscriptionStatus.grace
        ? l10n.subStatusGrace
        : l10n.subStatusActive;

    final String cycleText;
    if (expiry == null) {
      cycleText = l10n.subFoundingMemberForever;
    } else {
      final dateStr = _EditorialStatusSection._formatLocalizedDate(
        context,
        expiry.toLocal(),
      );
      cycleText = entitlement.cancelAtPeriodEnd
          ? l10n.subExpiresNoRenew(dateStr)
          : l10n.subAutoRenewsOn(dateStr);
    }

    return QfPlanSurface(
      padding: const EdgeInsets.all(22.0),
      radius: 20.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: QurafySpacing.space2,
            runSpacing: 6.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: QfQurafyProWordmark(
                  fontSize: 18.0,
                  textColor: Colors.white,
                  badgeSize: 9.5,
                ),
              ),
              _MinimalStatusDot(
                label: statusWord,
                isAccent: true,
                onDarkSurface: true,
              ),
            ],
          ),
          const SizedBox(height: 14.0),
          Text(
            l10n.subProFeaturesUnlocked,
            style: typo.body.copyWith(
              fontSize: 13.5,
              color: Colors.white.withValues(alpha: 0.86),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14.0),
          Container(height: 1.0, color: Colors.white.withValues(alpha: 0.10)),
          const SizedBox(height: 12.0),
          Text(
            cycleText,
            style: typo.caption.copyWith(
              fontSize: 12.0,
              color: Colors.white.withValues(alpha: 0.68),
              height: 1.4,
            ),
          ),
          if (isStale) ...[
            const SizedBox(height: 6.0),
            Text(
              l10n.subOfflineStatusNotice,
              style: typo.caption.copyWith(
                fontSize: 11.5,
                color: Colors.white.withValues(alpha: 0.52),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Indikator status minimalis berupa titik kecil (6dp) dan teks label, menggantikan
/// kapsul warna tebal yang terasa generik.
class _MinimalStatusDot extends StatelessWidget {
  final String label;
  final bool isAccent;
  final bool onDarkSurface;

  const _MinimalStatusDot({
    required this.label,
    required this.isAccent,
    this.onDarkSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    final dotColor = isAccent
        ? (onDarkSurface ? const Color(0xFF4ADE80) : colors.accent)
        : colors.faint;
    final textColor = onDarkSurface
        ? Colors.white.withValues(alpha: 0.88)
        : (isAccent ? colors.accent : colors.muted);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6.0,
          height: 6.0,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6.0),
        Text(
          label,
          style: typo.caption.copyWith(
            fontSize: 12.0,
            fontWeight: FontWeight.w500,
            color: textColor,
          ),
        ),
      ],
    );
  }
}

/// Kartu ajakan "Buka Qurafy Pro" yang bersih dan editorial di atas `QfPlanSurface`
/// tunggal untuk pengguna Gratis.
class _EditorialUnlockProCard extends StatelessWidget {
  final VoidCallback onOpenProTap;

  const _EditorialUnlockProCard({required this.onOpenProTap});

  @override
  Widget build(BuildContext context) {
    final typo = context.typography;

    return QfPlanSurface(
      padding: const EdgeInsets.all(22.0),
      radius: 20.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: QfQurafyProWordmark(
              fontSize: 15.5,
              textColor: Colors.white,
              badgeSize: 9.0,
            ),
          ),
          const SizedBox(height: 12.0),
          Text(
            context.l10n.subUnlockTitle,
            style: typo.heading.copyWith(
              fontSize: 18.0,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              height: 1.3,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            context.l10n.subUnlockSubtitle,
            style: typo.body.copyWith(
              fontSize: 13.0,
              color: Colors.white.withValues(alpha: 0.70),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18.0),
          QfButton(
            label: context.l10n.subUnlockCta,
            onPressed: onOpenProTap,
            variant: QfButtonVariant.light,
            size: QfButtonSize.lg,
            expand: true,
          ),
        ],
      ),
    );
  }
}

/// Kelompok baris aksi pengelolaan dengan ikon garis tipis (`muted`) tanpa
/// kotak latar, menjaga tampilan tetap ringan dan modern.
class _EditorialActionsCard extends StatelessWidget {
  static const double _kHorizontalPadding = QurafySpacing.space4 + 2.0;

  final bool isRestoring;
  final VoidCallback onRedeemCodeTap;
  final VoidCallback onRestorePurchasesTap;
  final VoidCallback? onManageInPlayTap;

  const _EditorialActionsCard({
    required this.isRestoring,
    required this.onRedeemCodeTap,
    required this.onRestorePurchasesTap,
    this.onManageInPlayTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;

    return QfSurfaceCard(
      child: Column(
        children: [
          _IconActionRow(
            icon: LucideIcons.ticket,
            title: l10n.subRedeemTitle,
            subtitle: l10n.subRedeemSubtitle,
            trailing: Icon(
              LucideIcons.chevronRight,
              size: 17.0,
              color: colors.faint,
            ),
            onTap: onRedeemCodeTap,
          ),
          Divider(
            height: 1.0,
            thickness: 1.0,
            indent: _kHorizontalPadding + 30.0,
            endIndent: _kHorizontalPadding,
            color: colors.edgeSoft,
          ),
          _IconActionRow(
            icon: LucideIcons.rotateCcw,
            title: l10n.subRestoreTitle,
            subtitle: isRestoring
                ? l10n.subRestoreSyncing
                : l10n.subRestoreSubtitle,
            trailing: isRestoring
                ? SizedBox(
                    width: 16.0,
                    height: 16.0,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.8,
                      color: colors.muted,
                    ),
                  )
                : Icon(
                    LucideIcons.chevronRight,
                    size: 17.0,
                    color: colors.faint,
                  ),
            onTap: isRestoring ? null : onRestorePurchasesTap,
          ),
          if (onManageInPlayTap != null) ...[
            Divider(
              height: 1.0,
              thickness: 1.0,
              indent: _kHorizontalPadding + 30.0,
              endIndent: _kHorizontalPadding,
              color: colors.edgeSoft,
            ),
            _IconActionRow(
              icon: LucideIcons.externalLink,
              title: l10n.subManageInPlayTitle,
              subtitle: l10n.subManageInPlaySubtitle,
              trailing: Icon(
                LucideIcons.chevronRight,
                size: 17.0,
                color: colors.faint,
              ),
              onTap: onManageInPlayTap,
            ),
          ],
        ],
      ),
    );
  }
}

/// Baris menu pengelolaan dengan ikon garis tipis (`18dp`, `muted`) yang bersih
/// tanpa bingkai kotak di belakangnya.
class _IconActionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  const _IconActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _EditorialActionsCard._kHorizontalPadding,
          vertical: 15.0,
        ),
        child: Row(
          children: [
            Icon(icon, size: 18.0, color: colors.muted),
            const SizedBox(width: 12.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typo.body.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: colors.ink,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: typo.caption.copyWith(
                      fontSize: 12.5,
                      color: colors.muted,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: QurafySpacing.space3),
            trailing,
          ],
        ),
      ),
    );
  }
}

/// Bagian riwayat langganan bergaya daftar bersih tanpa kotak ikon di setiap
/// baris dan tanpa empty-state bergaya template ilustrasi.
class _EditorialHistorySection extends StatelessWidget {
  final List<SubscriptionHistoryEntry>? entries;
  final Entitlement? entitlement;

  const _EditorialHistorySection({
    required this.entries,
    required this.entitlement,
  });

  List<SubscriptionHistoryEntry> _sampleEntries(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    return [
      SubscriptionHistoryEntry(
        title: l10n.subSampleYearlyTitle,
        dateLabel: DateFormat.yMMMd(locale).format(DateTime(2026, 12, 1)),
        sourceLabel: 'Google Play',
        statusLabel: l10n.subStatusActive,
        amountLabel: 'Rp199.000',
        isActive: true,
      ),
      SubscriptionHistoryEntry(
        title: l10n.subSampleMonthlyTitle,
        dateLabel: DateFormat.yMMMd(locale).format(DateTime(2026, 11, 1)),
        sourceLabel: 'Google Play',
        statusLabel: l10n.subStatusCompleted,
        amountLabel: 'Rp29.000',
      ),
      SubscriptionHistoryEntry(
        title: l10n.subSampleMonthlyTitle,
        dateLabel: DateFormat.yMMMd(locale).format(DateTime(2026, 10, 1)),
        sourceLabel: 'Google Play',
        statusLabel: l10n.subStatusCompleted,
        amountLabel: 'Rp29.000',
      ),
      SubscriptionHistoryEntry(
        title: l10n.subSampleVoucherTitle,
        dateLabel: DateFormat.yMMMd(locale).format(DateTime(2026, 3, 10)),
        sourceLabel: l10n.subSampleAccessCode,
        statusLabel: l10n.subStatusCompleted,
        amountLabel: 'Rp0',
      ),
    ];
  }

  List<SubscriptionHistoryEntry> _resolvedEntries(BuildContext context) {
    if (entries == null) return _sampleEntries(context);
    if (entries!.isNotEmpty) return entries!;

    final l10n = context.l10n;
    final current = entitlement;
    if (current != null && current.tier == SubscriptionTier.pro) {
      final isActive = current.isPro;
      final expiry = current.expiresAt;
      final dateLabel = expiry != null
          ? l10n.subHistoryUntil(
              _EditorialStatusSection._formatLocalizedDate(
                context,
                expiry.toLocal(),
              ),
            )
          : l10n.subHistoryNoExpiry;
      return [
        SubscriptionHistoryEntry(
          title: 'Qurafy Pro',
          dateLabel: dateLabel,
          sourceLabel: expiry != null
              ? l10n.subHistoryAccountSub
              : l10n.subHistoryFoundingMember,
          statusLabel: isActive ? l10n.subStatusActive : l10n.subStatusExpired,
          isActive: isActive,
        ),
      ];
    }

    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final l10n = context.l10n;
    final items = _resolvedEntries(context);

    if (items.isEmpty) {
      return QfSurfaceCard(
        padding: const EdgeInsets.symmetric(
          horizontal: _EditorialActionsCard._kHorizontalPadding,
          vertical: 20.0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.subHistoryEmptyTitle,
              style: typo.body.copyWith(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: colors.ink,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              l10n.subHistoryEmptyBody,
              style: typo.caption.copyWith(
                fontSize: 12.5,
                color: colors.muted,
                height: 1.45,
              ),
            ),
          ],
        ),
      );
    }

    return QfSurfaceCard(
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1.0,
                thickness: 1.0,
                indent: _EditorialActionsCard._kHorizontalPadding,
                endIndent: _EditorialActionsCard._kHorizontalPadding,
                color: colors.edgeSoft,
              ),
            _EditorialHistoryRow(entry: items[i]),
          ],
        ],
      ),
    );
  }
}

/// Satu baris riwayat transaksi tipografis tanpa ornamen kotak ikon.
class _EditorialHistoryRow extends StatelessWidget {
  final SubscriptionHistoryEntry entry;

  const _EditorialHistoryRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: _EditorialActionsCard._kHorizontalPadding,
        vertical: 15.0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: QurafySpacing.space2,
            runSpacing: 4.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                entry.title,
                style: typo.body.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: colors.ink,
                ),
              ),
              if (entry.amountLabel != null)
                Text(
                  entry.amountLabel!,
                  style: typo.body.copyWith(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                  ),
                )
              else
                _MinimalStatusDot(
                  label: entry.statusLabel,
                  isAccent: entry.isActive,
                ),
            ],
          ),
          const SizedBox(height: 4.0),
          Wrap(
            spacing: QurafySpacing.space2,
            runSpacing: 2.0,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${entry.sourceLabel} · ${entry.dateLabel}',
                style: typo.caption.copyWith(
                  fontSize: 12.5,
                  color: colors.muted,
                ),
              ),
              if (entry.amountLabel != null)
                _MinimalStatusDot(
                  label: entry.statusLabel,
                  isAccent: entry.isActive,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet input "Tukarkan kode" yang bersih dan responsif terhadap keyboard.
class _RedeemCodeBottomSheet extends StatefulWidget {
  const _RedeemCodeBottomSheet();

  static Future<String?> show(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _RedeemCodeBottomSheet(),
    );
  }

  @override
  State<_RedeemCodeBottomSheet> createState() => _RedeemCodeBottomSheetState();
}

class _RedeemCodeBottomSheetState extends State<_RedeemCodeBottomSheet> {
  final TextEditingController _codeController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _codeController.text.trim().toUpperCase();
    if (trimmed.isEmpty) {
      setState(() {
        _errorText = context.l10n.subRedeemEnterCodeError;
      });
      return;
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final l10n = context.l10n;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24.0)),
          border: Border.all(color: colors.edgeSoft, width: 1.0),
        ),
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space5,
          QurafySpacing.space3,
          QurafySpacing.space5,
          QurafySpacing.space5,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 32.0,
                    height: 4.0,
                    decoration: BoxDecoration(
                      color: colors.edge,
                      borderRadius: BorderRadius.circular(2.0),
                    ),
                  ),
                ),
                const SizedBox(height: QurafySpacing.space5),
                Text(
                  l10n.subRedeemTitle,
                  style: typo.heading.copyWith(
                    fontSize: 19.0,
                    fontWeight: FontWeight.w600,
                    color: colors.ink,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6.0),
                Text(
                  l10n.subRedeemSheetBody,
                  style: typo.body.copyWith(
                    fontSize: 13.5,
                    color: colors.muted,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: QurafySpacing.space4),
                QfTextField(
                  controller: _codeController,
                  autofocus: true,
                  hint: l10n.subRedeemInputHint,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  disableSuggestions: true,
                  isError: _errorText != null,
                  onChanged: (_) {
                    if (_errorText != null) {
                      setState(() {
                        _errorText = null;
                      });
                    }
                  },
                  onSubmitted: (_) => _submit(),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 6.0),
                  Text(
                    _errorText!,
                    style: typo.caption.copyWith(
                      fontSize: 12.0,
                      color: colors.danger,
                    ),
                  ),
                ],
                const SizedBox(height: QurafySpacing.space5),
                QfButton(
                  label: l10n.subRedeemSubmitCta,
                  onPressed: _submit,
                  variant: QfButtonVariant.dark,
                  size: QfButtonSize.lg,
                  expand: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Catatan tipis pembatalan toko dan tautan dokumen legal di dasar halaman.
class _MinimalLegalFooter extends StatelessWidget {
  const _MinimalLegalFooter();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final l10n = context.l10n;

    return Column(
      children: [
        Text(
          l10n.subLegalAutoRenew,
          textAlign: TextAlign.center,
          style: typo.caption.copyWith(
            fontSize: 11.5,
            color: colors.muted,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 2.0),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4.0,
          children: [
            TextButton(
              onPressed: () => context.push(LegalPage.termsPath),
              style: TextButton.styleFrom(
                foregroundColor: colors.muted,
                minimumSize: const Size(48.0, 44.0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 6.0,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.subTermsLink,
                style: typo.caption.copyWith(
                  fontSize: 11.5,
                  color: colors.muted,
                  decoration: TextDecoration.underline,
                  decorationColor: colors.faint,
                ),
              ),
            ),
            Text(
              '·',
              style: typo.caption.copyWith(fontSize: 12.0, color: colors.faint),
            ),
            TextButton(
              onPressed: () => context.push(LegalPage.privacyPath),
              style: TextButton.styleFrom(
                foregroundColor: colors.muted,
                minimumSize: const Size(48.0, 44.0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 6.0,
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                l10n.subPrivacyLink,
                style: typo.caption.copyWith(
                  fontSize: 11.5,
                  color: colors.muted,
                  decoration: TextDecoration.underline,
                  decorationColor: colors.faint,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
