import 'package:flutter/material.dart';

import '../design_system/spacing.dart';
import '../extensions/context_extension.dart';

/// Bottom sheet penawaran waktu pengganti saat server menolak jam kirim.
///
/// Dipakai layar pengingat dan layar pemberitahuan, jadi tinggal di
/// `core/widgets/`.
///
/// Kalimatnya diambil dari pesan server apa adanya; aplikasi tidak menyusun
/// kalimat penolakan sendiri, karena server yang memegang batas pergeseran dan
/// lebar jendela tenang — kalimat yang disusun ulang akan menyimpang begitu
/// salah satunya berubah.
class QfSendHourConflictSheet extends StatelessWidget {
  final String message;

  /// Jam kirim yang bisa dipakai, sudah dalam bentuk jam bulat.
  final List<int> options;

  final ValueChanged<int> onSelected;

  const QfSendHourConflictSheet({
    super.key,
    required this.message,
    required this.options,
    required this.onSelected,
  });

  static Future<void> show(
    BuildContext context, {
    required String message,
    required List<int> options,
    required ValueChanged<int> onSelected,
  }) {
    final colors = context.colors;

    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: colors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => QfSendHourConflictSheet(
        message: message,
        options: options,
        onSelected: onSelected,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          QurafySpacing.space4,
          QurafySpacing.space3,
          QurafySpacing.space4,
          QurafySpacing.space6,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.edgeSoft,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: QurafySpacing.space4),
            Text(
              context.l10n.coreSendHourConflictTitle,
              style: typography.heading.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.ink,
                fontSize: 16.0,
              ),
            ),
            const SizedBox(height: QurafySpacing.space2),
            Text(
              message,
              style: typography.body.copyWith(color: colors.muted, height: 1.5),
            ),
            if (options.isNotEmpty) ...[
              const SizedBox(height: QurafySpacing.space4),
              Text(
                context.l10n.coreSendHourConflictSubtitle,
                style: typography.caption.copyWith(color: colors.faint),
              ),
              const SizedBox(height: QurafySpacing.space2),
              Row(
                children: [
                  for (final hour in options) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          onSelected(hour);
                        },
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: colors.edge, width: 1),
                          padding: const EdgeInsets.symmetric(
                            vertical: QurafySpacing.space3,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              QurafySpacing.radiusXl,
                            ),
                          ),
                        ),
                        child: Text(
                          '${hour.toString().padLeft(2, '0')}:00',
                          style: typography.body.copyWith(
                            color: colors.ink,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    if (hour != options.last)
                      const SizedBox(width: QurafySpacing.space3),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
