import 'package:flutter/material.dart';
import 'package:qurafy_app/core/extensions/context_extension.dart';
import 'package:qurafy_app/core/widgets/qf_skeleton.dart';

/// Kerangka baris pemberitahuan saat daftar sedang dimuat.
///
/// Barisnya sengaja polos: kartu pemberitahuan memang berupa baris dengan
/// pemisah tipis, bukan kartu berbingkai, jadi kerangkanya mengikuti.
class QfNotificationListSkeleton extends StatelessWidget {
  final int rows;

  const QfNotificationListSkeleton({super.key, this.rows = 6});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      children: [
        for (var index = 0; index < rows; index++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: colors.edgeSoft, width: 1),
              ),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                QfSkeleton(width: 38, height: 38, borderRadius: 10),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      QfSkeleton(width: 160, height: 14),
                      SizedBox(height: 8),
                      QfSkeleton(width: double.infinity, height: 11),
                      SizedBox(height: 6),
                      QfSkeleton(width: 200, height: 11),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
