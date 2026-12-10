import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_identity.dart';
import '../../../../core/design_system/spacing.dart';
import '../../../../core/extensions/context_extension.dart';
import '../../../../core/widgets/buttons/qf_button.dart';
import '../../../../core/widgets/cards/qf_surface_card.dart';
import '../../../../core/widgets/qf_snack_bar.dart';
import '../../domain/entities/subscription_history_entry.dart';

/// Riwayat langganan dari server: memuat, kosong, gagal, atau daftar.
///
/// Tanpa nominal; setiap baris hanya jenis peristiwa, paket, dan waktu.
class SubscriptionHistoryTimeline extends StatelessWidget {
  final AsyncSnapshot<List<SubscriptionHistoryEntry>> snapshot;

  /// Pembuka tautan, bisa diganti test. Default membuka di luar aplikasi.
  final Future<bool> Function(Uri uri) launch;

  const SubscriptionHistoryTimeline({
    super.key,
    required this.snapshot,
    this.launch = _launchExternal,
  });

  static Future<bool> _launchExternal(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  static Uri playSubscriptionUri() => Uri.parse(
    'https://play.google.com/store/account/subscriptions'
    '?package=${AppIdentity.bundleId}',
  );

  Future<void> _openPlay(BuildContext context) async {
    try {
      if (await launch(playSubscriptionUri())) return;
    } catch (_) {
      // Jatuh ke pesan di bawah.
    }
    if (context.mounted) QfSnackBar.error(context, context.l10n.errorGeneric);
  }

  @override
  Widget build(BuildContext context) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const _HistoryMessageCard.loading();
    }
    if (snapshot.hasError) {
      return const _HistoryMessageCard.error();
    }

    final entries = snapshot.data ?? const [];
    if (entries.isEmpty) {
      return _HistoryWithPlayButton(
        onOpenPlay: () => _openPlay(context),
        child: const _HistoryMessageCard.empty(),
      );
    }

    return _HistoryWithPlayButton(
      onOpenPlay: () => _openPlay(context),
      child: QfSurfaceCard(
        child: Column(
          children: [
            for (var i = 0; i < entries.length; i++) ...[
              if (i > 0) const _HistoryDivider(),
              _HistoryRow(entry: entries[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _HistoryWithPlayButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onOpenPlay;

  const _HistoryWithPlayButton({required this.child, required this.onOpenPlay});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        child,
        const SizedBox(height: QurafySpacing.space3),
        Align(
          alignment: Alignment.centerLeft,
          child: QfButton(
            label: context.l10n.subHistoryOpenPlay,
            onPressed: onOpenPlay,
            variant: QfButtonVariant.secondary,
            size: QfButtonSize.sm,
          ),
        ),
      ],
    );
  }
}

enum _MessageKind { loading, empty, error }

class _HistoryMessageCard extends StatelessWidget {
  final _MessageKind kind;

  const _HistoryMessageCard.loading() : kind = _MessageKind.loading;

  const _HistoryMessageCard.empty() : kind = _MessageKind.empty;

  const _HistoryMessageCard.error() : kind = _MessageKind.error;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final l10n = context.l10n;

    return QfSurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
      child: kind == _MessageKind.loading
          ? Row(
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
                    l10n.subHistoryLoading,
                    style: typo.body.copyWith(
                      fontSize: 13.5,
                      color: colors.muted,
                    ),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  kind == _MessageKind.error
                      ? l10n.subHistoryErrorTitle
                      : l10n.subHistoryEmptyTitle,
                  style: typo.body.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: colors.ink,
                  ),
                ),
                const SizedBox(height: 4.0),
                Text(
                  kind == _MessageKind.error
                      ? l10n.subHistoryErrorBody
                      : l10n.subHistoryEmptyBody,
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
}

class _HistoryDivider extends StatelessWidget {
  const _HistoryDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1.0,
      thickness: 1.0,
      indent: 20.0,
      endIndent: 20.0,
      color: context.colors.edgeSoft,
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final SubscriptionHistoryEntry entry;

  const _HistoryRow({required this.entry});

  String _typeLabel(BuildContext context) {
    final l10n = context.l10n;
    return switch (entry.type) {
      SubscriptionHistoryType.purchase => l10n.subHistoryTypePurchase,
      SubscriptionHistoryType.renewal => l10n.subHistoryTypeRenewal,
      SubscriptionHistoryType.grace => l10n.subHistoryTypeGrace,
      SubscriptionHistoryType.cancelled => l10n.subHistoryTypeCancelled,
      SubscriptionHistoryType.expired => l10n.subHistoryTypeExpired,
      SubscriptionHistoryType.refunded => l10n.subHistoryTypeRefunded,
      SubscriptionHistoryType.revoked => l10n.subHistoryTypeRevoked,
      SubscriptionHistoryType.current => l10n.subHistoryTypeCurrent,
      SubscriptionHistoryType.unknown => l10n.subHistoryTypeUnknown,
    };
  }

  /// Paket diturunkan dari productId karena endpoint tidak mengirim nama
  /// tampilan. Produk tanpa penanda tahunan dianggap bulanan, sama seperti
  /// katalog Play saat ini.
  String _planLabel(BuildContext context) {
    final l10n = context.l10n;
    final period = entry.productId.toLowerCase().contains('year')
        ? l10n.subCycleYearly
        : l10n.subCycleMonthly;
    return 'Qurafy Pro · $period';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typography;
    final locale = Localizations.localeOf(context).toString();
    final dateLabel = DateFormat.yMMMd(locale)
        .format(entry.occurredAt.toLocal());

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 15.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: QurafySpacing.space2,
            runSpacing: 4.0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _typeLabel(context),
                style: typo.body.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: entry.type == SubscriptionHistoryType.current
                      ? colors.ink
                      : colors.muted,
                ),
              ),
              if (entry.isSandbox)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6.0,
                    vertical: 2.0,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: colors.edgeSoft),
                    borderRadius: BorderRadius.circular(4.0),
                  ),
                  child: Text(
                    context.l10n.subHistorySandboxTag,
                    style: typo.caption.copyWith(
                      fontSize: 10.5,
                      color: colors.muted,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4.0),
          Text(
            '${_planLabel(context)} · $dateLabel',
            style: typo.caption.copyWith(fontSize: 12.5, color: colors.muted),
          ),
        ],
      ),
    );
  }
}
